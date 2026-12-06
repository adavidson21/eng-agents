import { Routes } from '@angular/router';
import { OrdersPage } from './orders/orders.page';
import { OrderPage } from './orders/order.page';
import { RefundPage } from './refunds/refund.page';

export const routes: Routes = [
  { path: 'orders', component: OrdersPage },
  { path: 'orders/:id', component: OrderPage },
  { path: 'orders/:id/refund', component: RefundPage },
  { path: '', redirectTo: 'orders', pathMatch: 'full' },
];
