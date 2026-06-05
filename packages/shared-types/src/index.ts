export type UserRole = 'student' | 'vendor' | 'worker' | 'campus_partner' | 'admin';

export type OrderStatus = 'pending' | 'confirmed' | 'preparing' | 'ready' | 'delivered' | 'cancelled';

export interface UserProfile {
  id: string;
  phone: string;
  email?: string;
  name: string;
  role: UserRole;
  campus_id?: string;
}

export interface OrderItem {
  id: string;
  order_id: string;
  menu_item_id: string;
  quantity: number;
  unit_price: number;
}
