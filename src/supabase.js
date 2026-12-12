import { createClient } from '@supabase/supabase-js';

const url = import.meta.env.VITE_SUPABASE_URL?.trim();
const key = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim();
export const cloudConfigured = Boolean(url && key);
export const supabase = cloudConfigured ? createClient(url, key) : null;

const dateOnly = (days) => {
  const date = new Date();
  date.setDate(date.getDate() + days);
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');
  return `${date.getFullYear()}-${month}-${day}`;
};
const dayOffset = (value) => {
  if (!value) return null;
  const date = new Date(`${value}T00:00:00`);
  const now = new Date();
  now.setHours(0, 0, 0, 0);
  return Math.round((date.getTime() - now.getTime()) / 86400000);
};
const iconFor = (category) => ({
  Produce: '🥑', Dairy: '🥛', 'Dairy & alternatives': '🥛',
  Bakery: '🍞', Protein: '🥚', Pantry: '🫙', Other: '🍃',
}[category] || '🍃');

export async function loadCloudData(userId) {
  const [foodResult, listResult] = await Promise.all([
    supabase.from('food_items').select('*').eq('user_id', userId).order('expiry_date'),
    supabase.from('shopping_items').select('label').eq('user_id', userId).order('position'),
  ]);
  if (foodResult.error) throw foodResult.error;
  if (listResult.error) throw listResult.error;
  return {
    foods: foodResult.data.map(row => ({
      id: row.id, name: row.name, category: row.category,
      qty: Number(row.quantity), unit: row.unit,
      expiry: dayOffset(row.expiry_date), expiryMode: row.expiry_mode || (row.expiry_date ? 'package' : 'none'),
      purchasedOn: row.purchased_on || null, itemState: row.item_state || 'whole',
      price: Number(row.price),
      location: row.location, used: row.is_consumed,
      usedAt: row.consumed_at, icon: iconFor(row.category),
    })),
    list: listResult.data.map(row => row.label),
  };
}

export async function saveCloudData(userId, foods, list) {
  const existing = await supabase.from('food_items').select('id').eq('user_id', userId);
  if (existing.error) throw existing.error;
  const currentIds = new Set(foods.map(item => String(item.id)));
  const obsolete = existing.data.filter(row => !currentIds.has(row.id));
  for (const row of obsolete) {
    const result = await supabase.from('food_items').delete().eq('user_id', userId).eq('id', row.id);
    if (result.error) throw result.error;
  }
  if (foods.length) {
    const result = await supabase.from('food_items').upsert(foods.map(item => ({
      user_id: userId, id: String(item.id), name: item.name,
      category: item.category, quantity: item.qty, unit: item.unit,
      expiry_date: item.expiry === null || item.expiry === undefined ? null : dateOnly(item.expiry),
      expiry_mode: item.expiryMode || (item.expiry === null || item.expiry === undefined ? 'none' : 'package'),
      purchased_on: item.purchasedOn || null, item_state: item.itemState || 'whole',
      price: item.price || 0,
      location: item.location || 'Fridge', is_consumed: Boolean(item.used),
      consumed_at: item.usedAt || null,
    })), { onConflict: 'user_id,id' });
    if (result.error) throw result.error;
  }
  const clear = await supabase.from('shopping_items').delete().eq('user_id', userId);
  if (clear.error) throw clear.error;
  if (list.length) {
    const insert = await supabase.from('shopping_items').insert(list.map((label, position) => ({
      user_id: userId, label, position,
    })));
    if (insert.error) throw insert.error;
  }
}
