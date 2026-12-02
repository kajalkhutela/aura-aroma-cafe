create extension if not exists pgcrypto;

create table if not exists public.menu_items (
    id text primary key check (length(id) between 1 and 80),
    name text not null check (length(name) between 1 and 100),
    category text not null check (category in ('chinese', 'snacks', 'burgers', 'pizza', 'beverages')),
    label text not null check (length(label) between 1 and 80),
    description text not null default '' check (length(description) <= 500),
    image_url text not null check (image_url ~ '^https://'),
    alt_text text not null default '' check (length(alt_text) <= 160),
    price text not null default '' check (length(price) <= 40),
    active boolean not null default true,
    sort_order integer not null default 0,
    updated_at timestamptz not null default now()
);

create table if not exists public.offers (
    id text primary key check (length(id) between 1 and 80),
    badge text not null check (length(badge) between 1 and 60),
    title text not null check (length(title) between 1 and 100),
    description text not null check (length(description) between 1 and 500),
    special_price text not null check (length(special_price) between 1 and 40),
    regular_price text not null default '' check (length(regular_price) <= 40),
    terms text not null default '' check (length(terms) <= 500),
    image_url text not null check (image_url ~ '^https://'),
    active boolean not null default true,
    expires_at timestamptz,
    updated_at timestamptz not null default now()
);

create table if not exists public.contact_requests (
    id bigint generated always as identity primary key,
    name text not null check (length(name) between 1 and 100),
    phone text not null check (length(phone) between 7 and 25),
    message text not null check (length(message) between 1 and 1000),
    resolved boolean not null default false,
    created_at timestamptz not null default now()
);

create table if not exists public.cafe_settings (
    id text primary key check (id = 'main'),
    address text not null check (length(address) between 1 and 300),
    opening_hours text not null check (length(opening_hours) between 1 and 120),
    phone text not null default '' check (length(phone) <= 30 and phone ~ '^[+0-9(). -]*$'),
    whatsapp_number text not null default '' check (whatsapp_number ~ '^[0-9]{0,20}$'),
    instagram_url text not null default '' check (instagram_url = '' or instagram_url ~ '^https://(www\.)?instagram\.com/'),
    updated_at timestamptz not null default now()
);

create or replace function public.is_cafe_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
    select coalesce(auth.jwt() -> 'app_metadata' ->> 'role' = 'cafe_admin', false);
$$;

alter table public.menu_items enable row level security;
alter table public.offers enable row level security;
alter table public.contact_requests enable row level security;
alter table public.cafe_settings enable row level security;

drop policy if exists "Public can read active menu" on public.menu_items;
create policy "Public can read active menu"
    on public.menu_items for select to anon, authenticated
    using (active or (select public.is_cafe_admin()));

drop policy if exists "Cafe admins manage menu" on public.menu_items;
create policy "Cafe admins manage menu"
    on public.menu_items for all to authenticated
    using ((select public.is_cafe_admin()))
    with check ((select public.is_cafe_admin()));

drop policy if exists "Public can read active offers" on public.offers;
create policy "Public can read active offers"
    on public.offers for select to anon, authenticated
    using (active and (expires_at is null or expires_at > now()) or (select public.is_cafe_admin()));

drop policy if exists "Cafe admins manage offers" on public.offers;
create policy "Cafe admins manage offers"
    on public.offers for all to authenticated
    using ((select public.is_cafe_admin()))
    with check ((select public.is_cafe_admin()));

drop policy if exists "Visitors can submit contact requests" on public.contact_requests;
create policy "Visitors can submit contact requests"
    on public.contact_requests for insert to anon, authenticated
    with check (
        length(trim(name)) between 1 and 100
        and length(trim(phone)) between 7 and 25
        and phone ~ '^[+0-9(). -]+$'
        and length(trim(message)) between 1 and 1000
    );

drop policy if exists "Cafe admins read contact requests" on public.contact_requests;
create policy "Cafe admins read contact requests"
    on public.contact_requests for select to authenticated
    using ((select public.is_cafe_admin()));

drop policy if exists "Cafe admins resolve contact requests" on public.contact_requests;
create policy "Cafe admins resolve contact requests"
    on public.contact_requests for update to authenticated
    using ((select public.is_cafe_admin()))
    with check ((select public.is_cafe_admin()));

drop policy if exists "Public can read cafe settings" on public.cafe_settings;
create policy "Public can read cafe settings"
    on public.cafe_settings for select to anon, authenticated
    using (true);

drop policy if exists "Cafe admins manage cafe settings" on public.cafe_settings;
create policy "Cafe admins manage cafe settings"
    on public.cafe_settings for all to authenticated
    using ((select public.is_cafe_admin()))
    with check ((select public.is_cafe_admin()));

grant usage on schema public to anon, authenticated;
grant select on public.menu_items, public.offers to anon, authenticated;
grant insert, update, delete on public.menu_items, public.offers to authenticated;
grant select on public.cafe_settings to anon, authenticated;
grant insert, update on public.cafe_settings to authenticated;
grant insert on public.contact_requests to anon, authenticated;
grant select, update on public.contact_requests to authenticated;

insert into public.menu_items (id, name, category, label, description, image_url, alt_text, sort_order)
values
    ('hakka-noodles', 'Hakka Noodles', 'chinese', 'Chinese Specials', 'Ask our team about today''s availability and preparation details.', 'https://images.unsplash.com/photo-1585032226651-759b368d7246?auto=format&fit=crop&q=82&w=700', 'Hakka noodles', 10),
    ('fried-rice', 'Fried Rice', 'chinese', 'Chinese Specials', 'Ask our team about today''s availability and preparation details.', 'https://images.unsplash.com/photo-1603133872878-684f208fb84b?auto=format&fit=crop&q=82&w=700', 'Fried rice', 20),
    ('veg-manchurian', 'Veg Manchurian', 'chinese', 'Chinese Specials', 'Ask our team about today''s availability and preparation details.', 'https://images.unsplash.com/photo-1625938145744-e380515399bf?auto=format&fit=crop&q=82&w=700', 'Vegetable Manchurian', 30),
    ('momos', 'Momos', 'snacks', 'Momos & Snacks', 'Ask our team about available options and preparation details.', 'https://images.unsplash.com/photo-1601050690597-df0568f70950?auto=format&fit=crop&q=82&w=700', 'Momos', 40),
    ('spring-rolls', 'Spring Rolls', 'snacks', 'Momos & Snacks', 'Ask our team about today''s availability and preparation details.', 'https://images.unsplash.com/photo-1601050690597-df0568f70950?auto=format&fit=crop&q=82&w=700', 'Spring rolls', 50),
    ('classic-veg-burger', 'Classic Veg Burger', 'burgers', 'Burgers & Sandwiches', 'Ask our team about today''s availability and preparation details.', 'https://images.unsplash.com/photo-1571091718767-18b5b1457add?auto=format&fit=crop&q=82&w=700', 'Classic veg burger', 60),
    ('sandwiches', 'Sandwiches', 'burgers', 'Burgers & Sandwiches', 'Ask our team about available options and preparation details.', 'https://images.unsplash.com/photo-1528735602780-2552fd46c7af?auto=format&fit=crop&q=82&w=700', 'Cafe sandwich', 70),
    ('pizza-varieties', 'Pizza Varieties', 'pizza', 'Pizza', 'Ask our team about available varieties and today''s options.', 'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&q=82&w=700', 'Pizza', 80),
    ('cold-drinks', 'Cold Drinks', 'beverages', 'Beverages', 'Ask our team about available beverage options.', 'https://images.unsplash.com/photo-1544145945-f90425340c7e?auto=format&fit=crop&q=82&w=700', 'Refreshing cold drink', 90),
    ('coffee', 'Coffee', 'beverages', 'Beverages', 'Ask our team about available coffee options.', 'https://images.unsplash.com/photo-1517701604599-bb29b565090c?auto=format&fit=crop&q=82&w=700', 'Cup of coffee', 100),
    ('other-beverages', 'Other Beverages', 'beverages', 'Beverages', 'Ask our team about available beverage options.', 'https://images.unsplash.com/photo-1544145945-f90425340c7e?auto=format&fit=crop&q=82&w=700', 'Refreshing beverage', 110)
on conflict (id) do nothing;

insert into public.offers (id, badge, title, description, special_price, regular_price, terms, image_url)
values (
    'royal-combo',
    'THURSDAY SPECIAL',
    'ROYAL COMBO',
    'Classic Veg Burger + French Fries + Cold Drink.',
    '₹99',
    '₹129',
    'For Royal Treats members only, subject to offer conditions.',
    'https://images.unsplash.com/photo-1594212699903-ec8a3eca50f5?auto=format&fit=crop&q=85&w=1100'
)
on conflict (id) do nothing;

insert into public.cafe_settings (id, address, opening_hours, phone, whatsapp_number)
values (
    'main',
    'Aura & Aroma Cafe' || E'\n' || 'Dudhola, University Road' || E'\n' || 'Palwal, Haryana, India.',
    '10:00 AM – 9:00 PM',
    '+91 82953 57959',
    '918295357959'
)
on conflict (id) do nothing;

do $$
begin
    if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
        begin
            alter publication supabase_realtime add table public.menu_items;
        exception when duplicate_object then null;
        end;
        begin
            alter publication supabase_realtime add table public.offers;
        exception when duplicate_object then null;
        end;
        begin
            alter publication supabase_realtime add table public.cafe_settings;
        exception when duplicate_object then null;
        end;
        begin
            alter publication supabase_realtime add table public.contact_requests;
        exception when duplicate_object then null;
        end;
    end if;
end
$$;
