create extension if not exists "pgcrypto";

create table campuses (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  short_name text not null,
  city text not null,
  latitude numeric,
  longitude numeric,
  is_active boolean not null default false,
  student_population integer,
  hostel_capacity integer,
  created_at timestamptz not null default now()
);

create table users (
  id uuid primary key references auth.users(id),
  phone text unique not null,
  email text,
  full_name text not null,
  role text not null check (role in ('student','vendor','worker','campus_partner','admin')),
  campus_id uuid references campuses(id) on delete set null,
  vendor_id uuid,
  is_premium boolean not null default false,
  avatar_url text,
  fcm_token text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  last_seen_at timestamptz,
  is_active boolean not null default true
);

create table vendors (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.users(id) on delete restrict,
  campus_id uuid not null references campuses(id) on delete restrict,
  business_name text not null,
  location_description text not null,
  phone text not null,
  commission_rate numeric not null default 0.10,
  packaging_markup numeric not null default 5.00,
  is_active boolean not null default false,
  is_plateless boolean not null default false,
  opening_time time not null,
  closing_time time not null,
  night_service boolean not null default false,
  created_at timestamptz not null default now(),
  contract_signed_at timestamptz
);

alter table users
  add constraint users_vendor_id_fkey foreign key (vendor_id) references vendors(id) on delete set null;

create table menu_items (
  id uuid primary key default gen_random_uuid(),
  vendor_id uuid not null references vendors(id) on delete cascade,
  name text not null,
  description text,
  price numeric not null,
  category text not null check (category in ('base','protein','side','starter','beverage','combo')),
  is_base boolean not null default false,
  packaging_type text not null check (packaging_type in ('branded_wrap','kraft_bowl','deli_box','kraft_cup','clear_cup')),
  image_url text,
  is_available boolean not null default true,
  prep_time_minutes integer not null,
  sort_order integer not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table orders (
  id uuid primary key default gen_random_uuid(),
  order_number text unique not null,
  student_id uuid references public.users(id) on delete restrict,
  vendor_id uuid references vendors(id) on delete restrict,
  campus_id uuid references campuses(id) on delete restrict,
  status text not null check (status in ('pending','confirmed','preparing','ready','out_for_delivery','delivered','cancelled')),
  delivery_type text not null check (delivery_type in ('pickup','delivery','scheduled_delivery')),
  delivery_fee numeric not null default 0,
  scheduled_time timestamptz,
  delivery_location text,
  delivery_run_id uuid,
  subtotal numeric not null,
  total numeric not null,
  commission_amount numeric not null,
  packaging_units integer not null,
  loyalty_points_earned integer not null default 0,
  notes text,
  created_at timestamptz not null default now(),
  confirmed_at timestamptz,
  ready_at timestamptz,
  delivered_at timestamptz
);

create table order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references orders(id) on delete cascade,
  menu_item_id uuid references menu_items(id) on delete restrict,
  item_name text not null,
  item_price numeric not null,
  quantity integer not null default 1,
  line_total numeric not null,
  packaging_type text not null,
  is_upsell boolean not null default false
);

create table payments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid references orders(id) on delete restrict,
  student_id uuid references public.users(id) on delete restrict,
  mpesa_reference text,
  mpesa_checkout_request_id text not null,
  amount numeric not null,
  phone_number text not null,
  status text not null check (status in ('pending','confirmed','failed','refunded')),
  failure_reason text,
  initiated_at timestamptz not null default now(),
  confirmed_at timestamptz
);

create table loyalty_points (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.users(id) on delete cascade,
  order_id uuid references orders(id) on delete set null,
  points integer not null,
  type text not null check (type in ('order_earn','preorder_bonus','photo_tag','referral','redemption')),
  balance_after integer not null,
  description text not null,
  created_at timestamptz not null default now()
);

create table packaging_inventory (
  id uuid primary key default gen_random_uuid(),
  vendor_id uuid not null references vendors(id) on delete cascade,
  packaging_type text not null check (packaging_type in ('branded_wrap','kraft_bowl','deli_box','kraft_cup_small','kraft_cup_large','clear_cup','monogram_sticker')),
  current_stock integer not null,
  reorder_threshold integer not null,
  ai_adjusted_threshold integer,
  last_restock_at timestamptz,
  last_alert_sent_at timestamptz,
  updated_at timestamptz not null default now()
);

create table delivery_runs (
  id uuid primary key default gen_random_uuid(),
  vendor_id uuid not null references vendors(id) on delete restrict,
  worker_id uuid references public.users(id) on delete restrict,
  campus_id uuid references campuses(id) on delete restrict,
  delivery_location text not null,
  scheduled_time timestamptz,
  status text not null check (status in ('pending','accepted','in_progress','completed')),
  order_count integer not null default 0,
  total_delivery_fee numeric not null default 0,
  accepted_at timestamptz,
  departed_at timestamptz,
  completed_at timestamptz,
  campus_swift_run_id text,
  created_at timestamptz not null default now()
);

alter table orders
  add constraint orders_delivery_run_id_fkey foreign key (delivery_run_id) references delivery_runs(id) on delete set null;

create table audit_log (
  id uuid primary key default gen_random_uuid(),
  vendor_id uuid not null references vendors(id) on delete restrict,
  audit_date date not null,
  audit_hour integer,
  orders_in_system integer not null,
  packaging_units_used integer not null,
  mpesa_settlements numeric not null,
  expected_revenue numeric not null,
  discrepancy_flag boolean not null default false,
  discrepancy_detail text,
  ai_anomaly_flag boolean not null default false,
  ai_anomaly_detail text,
  reviewed_by uuid references public.users(id) on delete restrict,
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

create table supplier_contacts (
  id uuid primary key default gen_random_uuid(),
  vendor_id uuid not null references vendors(id) on delete cascade,
  supplier_name text not null,
  contact_phone text not null,
  supplies text[] not null,
  is_active boolean not null default true,
  last_alert_sent_at timestamptz,
  created_at timestamptz not null default now()
);

create table campus_partners (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete restrict,
  campus_id uuid not null references campuses(id) on delete restrict,
  commission_rate numeric not null default 0.08,
  total_earnings numeric not null default 0,
  vendor_count integer not null default 0,
  is_active boolean not null default true,
  joined_at timestamptz not null default now()
);

create table subscriptions (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.users(id) on delete cascade,
  campus_id uuid references campuses(id) on delete restrict,
  plan text not null check (plan in ('night_5','lunch_5','combo_10')),
  price_monthly numeric not null,
  meals_remaining integer not null,
  status text not null check (status in ('active','paused','cancelled','expired')),
  started_at timestamptz not null,
  renews_at timestamptz not null,
  cancelled_at timestamptz
);

create table notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  title text not null,
  body text not null,
  type text not null,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create or replace function set_updated_at() returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger set_updated_at_on_users before update on users for each row execute function set_updated_at();
create trigger set_updated_at_on_menu_items before update on menu_items for each row execute function set_updated_at();
create trigger set_updated_at_on_orders before update on orders for each row execute function set_updated_at();
create trigger set_updated_at_on_packaging_inventory before update on packaging_inventory for each row execute function set_updated_at();

create index if not exists idx_orders_student_id on orders(student_id);
create index if not exists idx_orders_vendor_id on orders(vendor_id);
create index if not exists idx_orders_campus_id on orders(campus_id);
create index if not exists idx_orders_status on orders(status);
create index if not exists idx_orders_created_at on orders(created_at);
create index if not exists idx_order_items_order_id on order_items(order_id);
create index if not exists idx_order_items_menu_item_id on order_items(menu_item_id);
create index if not exists idx_payments_order_id on payments(order_id);
create index if not exists idx_payments_student_id on payments(student_id);
create index if not exists idx_payments_status on payments(status);
create index if not exists idx_payments_checkout_request_id on payments(mpesa_checkout_request_id);
create index if not exists idx_loyalty_points_student_id on loyalty_points(student_id);
create index if not exists idx_loyalty_points_created_at on loyalty_points(created_at);
create index if not exists idx_menu_items_vendor_id on menu_items(vendor_id);
create index if not exists idx_menu_items_is_available on menu_items(is_available);
create index if not exists idx_menu_items_category on menu_items(category);
create index if not exists idx_delivery_runs_vendor_id on delivery_runs(vendor_id);
create index if not exists idx_delivery_runs_worker_id on delivery_runs(worker_id);
create index if not exists idx_delivery_runs_status on delivery_runs(status);
create index if not exists idx_audit_log_vendor_id on audit_log(vendor_id);
create index if not exists idx_audit_log_audit_date on audit_log(audit_date);
create index if not exists idx_audit_log_discrepancy_flag on audit_log(discrepancy_flag);
create index if not exists idx_packaging_inventory_vendor_id on packaging_inventory(vendor_id);
create index if not exists idx_packaging_inventory_packaging_type on packaging_inventory(packaging_type);
