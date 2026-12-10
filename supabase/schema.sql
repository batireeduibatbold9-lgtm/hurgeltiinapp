-- Crave Food Delivery schema for Supabase. Run in Supabase SQL Editor.
create extension if not exists pgcrypto;
create type public.order_status as enum ('pending','confirmed','preparing','picked_up','delivering','delivered','cancelled');

create table public.profiles (id uuid primary key references auth.users(id) on delete cascade, full_name text, phone text, role text not null default 'customer' check (role in ('customer','admin','courier')), created_at timestamptz not null default now());
create table public.restaurants (id uuid primary key default gen_random_uuid(), name text not null, description text, image_url text, address text, latitude double precision, longitude double precision, is_open boolean not null default true, created_at timestamptz not null default now());
create table public.products (id uuid primary key default gen_random_uuid(), restaurant_id uuid not null references public.restaurants(id) on delete cascade, name text not null, description text, category text, price integer not null check (price >= 0), image_url text, is_available boolean not null default true, created_at timestamptz not null default now());
create table public.addresses (id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade, label text, address text not null, latitude double precision, longitude double precision, created_at timestamptz not null default now());
create table public.orders (id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade, restaurant_id uuid references public.restaurants(id), status public.order_status not null default 'pending', total_amount integer not null check (total_amount >= 0), delivery_address text not null, delivery_latitude double precision, delivery_longitude double precision, created_at timestamptz not null default now(), updated_at timestamptz not null default now());
create table public.order_items (id uuid primary key default gen_random_uuid(), order_id uuid not null references public.orders(id) on delete cascade, product_id uuid references public.products(id), quantity integer not null check (quantity > 0), unit_price integer not null check (unit_price >= 0));
create table public.deliveries (id uuid primary key default gen_random_uuid(), order_id uuid not null unique references public.orders(id) on delete cascade, courier_id uuid references public.profiles(id), picked_up_at timestamptz, delivered_at timestamptz, created_at timestamptz not null default now());
create table public.driver_locations (id bigint generated always as identity primary key, courier_id uuid not null references public.profiles(id) on delete cascade, order_id uuid references public.orders(id) on delete cascade, latitude double precision not null, longitude double precision not null, recorded_at timestamptz not null default now());
create table public.order_status_history (id uuid primary key default gen_random_uuid(), order_id uuid not null references public.orders(id) on delete cascade, status public.order_status not null, note text, created_at timestamptz not null default now());

create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path = '' as $$ begin insert into public.profiles (id, full_name) values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', '')); return new; end; $$;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.addresses enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.deliveries enable row level security;
alter table public.driver_locations enable row level security;
alter table public.order_status_history enable row level security;
alter table public.restaurants enable row level security;
alter table public.products enable row level security;

create policy "Profiles read own" on public.profiles for select to authenticated using (id = (select auth.uid()));
revoke update on public.profiles from authenticated;
grant update (full_name, phone) on public.profiles to authenticated;
create policy "Profiles update own" on public.profiles for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));
create policy "Restaurants public read" on public.restaurants for select to anon, authenticated using (true);
create policy "Products public read" on public.products for select to anon, authenticated using (is_available = true);
create policy "Addresses own rows" on public.addresses for all to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "Orders customer read own" on public.orders for select to authenticated using (user_id = (select auth.uid()));
create policy "Orders customer create own" on public.orders for insert to authenticated with check (user_id = (select auth.uid()));
create policy "Order items read own order" on public.order_items for select to authenticated using (exists (select 1 from public.orders o where o.id = order_id and o.user_id = (select auth.uid())));
create policy "Order items add to own order" on public.order_items for insert to authenticated with check (exists (select 1 from public.orders o where o.id = order_id and o.user_id = (select auth.uid())));
create policy "Deliveries read own" on public.deliveries for select to authenticated using (exists (select 1 from public.orders o where o.id = order_id and o.user_id = (select auth.uid())) or courier_id = (select auth.uid()));
create policy "Driver locations read own delivery" on public.driver_locations for select to authenticated using (courier_id = (select auth.uid()) or exists (select 1 from public.orders o where o.id = order_id and o.user_id = (select auth.uid())));
create policy "Driver locations courier insert" on public.driver_locations for insert to authenticated with check (courier_id = (select auth.uid()) and exists (select 1 from public.deliveries d where d.order_id = order_id and d.courier_id = (select auth.uid())));
create policy "Order history read own" on public.order_status_history for select to authenticated using (exists (select 1 from public.orders o where o.id = order_id and o.user_id = (select auth.uid())));

alter publication supabase_realtime add table public.orders;
alter publication supabase_realtime add table public.driver_locations;