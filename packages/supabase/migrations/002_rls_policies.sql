alter table campuses enable row level security;
create policy "public read active campuses" on campuses for select using (is_active);
create policy "admin full access campuses" on campuses for all using (auth.jwt() ->> 'role' = 'admin');

alter table users enable row level security;
create policy "users select own profile" on users for select using (
  auth.uid() = id
  or auth.jwt() ->> 'role' = 'admin'
);
create policy "users update own profile" on users for update using (
  auth.uid() = id
  or auth.jwt() ->> 'role' = 'admin'
);
create policy "users insert own profile" on users for insert with check (
  auth.uid() = id
);
create policy "admin full access users" on users for delete using (
  auth.jwt() ->> 'role' = 'admin'
);

alter table vendors enable row level security;
create policy "vendors select own" on vendors for select using (
  auth.jwt() ->> 'role' = 'vendor'
  and id = (
    select vendor_id from public.users where id = auth.uid()
  )
);
create policy "vendors update own" on vendors for update using (
  auth.jwt() ->> 'role' = 'vendor'
  and id = (
    select vendor_id from public.users where id = auth.uid()
  )
);
create policy "public read vendors" on vendors for select using (is_active);
create policy "admin full access vendors" on vendors for all using (
  auth.jwt() ->> 'role' = 'admin'
);

alter table menu_items enable row level security;
create policy "public read available menu" on menu_items for select using (is_available);
create policy "vendors update own menu" on menu_items for update using (
  auth.jwt() ->> 'role' = 'vendor'
  and vendor_id = (
    select vendor_id from public.users where id = auth.uid()
  )
);
create policy "admin full access menu" on menu_items for all using (
  auth.jwt() ->> 'role' = 'admin'
);

alter table orders enable row level security;
create policy "students select own orders" on orders for select using (
  auth.uid() = student_id
);
create policy "students insert own orders" on orders for insert with check (
  auth.uid() = student_id
);
create policy "vendors select own orders" on orders for select using (
  auth.jwt() ->> 'role' = 'vendor'
  and vendor_id = (
    select vendor_id from public.users where id = auth.uid()
  )
);
create policy "vendors update own orders" on orders for update using (
  auth.jwt() ->> 'role' = 'vendor'
  and vendor_id = (
    select vendor_id from public.users where id = auth.uid()
  )
);
create policy "admin full access orders" on orders for all using (
  auth.jwt() ->> 'role' = 'admin'
);

alter table order_items enable row level security;
create policy "order_items select if order visible" on order_items for select using (
  exists (
    select 1 from public.orders o
    where o.id = order_id
      and (
        auth.uid() = o.student_id
        or (
          auth.jwt() ->> 'role' = 'vendor'
          and o.vendor_id = (
            select vendor_id from public.users where id = auth.uid()
          )
        )
        or auth.jwt() ->> 'role' = 'admin'
      )
  )
);
create policy "admin full access order_items" on order_items for all using (
  auth.jwt() ->> 'role' = 'admin'
);

alter table payments enable row level security;
create policy "students select own payments" on payments for select using (
  auth.uid() = student_id
);
create policy "admin full access payments" on payments for all using (
  auth.jwt() ->> 'role' = 'admin'
);

alter table loyalty_points enable row level security;
create policy "students select own loyalty points" on loyalty_points for select using (
  auth.uid() = student_id
);
create policy "admin full access loyalty points" on loyalty_points for all using (
  auth.jwt() ->> 'role' = 'admin'
);

alter table packaging_inventory enable row level security;
create policy "vendors select own packaging inventory" on packaging_inventory for select using (
  auth.jwt() ->> 'role' = 'vendor'
  and vendor_id = (
    select vendor_id from public.users where id = auth.uid()
  )
);
create policy "vendors update own packaging inventory" on packaging_inventory for update using (
  auth.jwt() ->> 'role' = 'vendor'
  and vendor_id = (
    select vendor_id from public.users where id = auth.uid()
  )
);
create policy "admin full access packaging inventory" on packaging_inventory for all using (
  auth.jwt() ->> 'role' = 'admin'
);

alter table delivery_runs enable row level security;
create policy "workers select own delivery runs" on delivery_runs for select using (
  auth.jwt() ->> 'role' = 'worker'
  and worker_id = auth.uid()
);
create policy "workers update own delivery runs" on delivery_runs for update using (
  auth.jwt() ->> 'role' = 'worker'
  and worker_id = auth.uid()
);
create policy "vendors select own delivery runs" on delivery_runs for select using (
  auth.jwt() ->> 'role' = 'vendor'
  and vendor_id = (
    select vendor_id from public.users where id = auth.uid()
  )
);
create policy "admin full access delivery runs" on delivery_runs for all using (
  auth.jwt() ->> 'role' = 'admin'
);

alter table audit_log enable row level security;
create policy "admin access audit log" on audit_log for all using (
  auth.jwt() ->> 'role' = 'admin'
);

alter table supplier_contacts enable row level security;
create policy "vendors select own supplier contacts" on supplier_contacts for select using (
  auth.jwt() ->> 'role' = 'vendor'
  and vendor_id = (
    select vendor_id from public.users where id = auth.uid()
  )
);
create policy "vendors update own supplier contacts" on supplier_contacts for update using (
  auth.jwt() ->> 'role' = 'vendor'
  and vendor_id = (
    select vendor_id from public.users where id = auth.uid()
  )
);
create policy "admin full access supplier contacts" on supplier_contacts for all using (
  auth.jwt() ->> 'role' = 'admin'
);

alter table campus_partners enable row level security;
create policy "campus partners select own" on campus_partners for select using (
  auth.jwt() ->> 'role' = 'campus_partner'
  and user_id = auth.uid()
);
create policy "campus partners update own" on campus_partners for update using (
  auth.jwt() ->> 'role' = 'campus_partner'
  and user_id = auth.uid()
);
create policy "admin full access campus partners" on campus_partners for all using (
  auth.jwt() ->> 'role' = 'admin'
);

alter table subscriptions enable row level security;
create policy "students select own subscriptions" on subscriptions for select using (
  auth.uid() = student_id
);
create policy "admin full access subscriptions" on subscriptions for all using (
  auth.jwt() ->> 'role' = 'admin'
);

alter table notifications enable row level security;
create policy "users select own notifications" on notifications for select using (
  auth.uid() = user_id
);
create policy "users update own notifications" on notifications for update using (
  auth.uid() = user_id
);
create policy "admin full access notifications" on notifications for all using (
  auth.jwt() ->> 'role' = 'admin'
);
