const rules = [
  { match: /\bapple\b/i, storage: 'Fridge', state: 'whole', min: 28, max: 42, confidence: 'Medium', source: 'FDA / FoodKeeper' },
  { match: /\bapple\b/i, storage: 'Pantry', state: 'whole', min: 14, max: 21, confidence: 'Medium', source: 'FDA / FoodKeeper' },
  { match: /leftover|cooked/i, storage: 'Fridge', state: 'cooked', min: 3, max: 4, confidence: 'High', source: 'FoodSafety.gov cold storage chart' },
  { match: /chicken|turkey|poultry/i, storage: 'Fridge', state: 'raw', min: 1, max: 2, confidence: 'High', source: 'FoodSafety.gov cold storage chart' },
  { match: /ground beef|ground meat|hamburger/i, storage: 'Fridge', state: 'raw', min: 1, max: 2, confidence: 'High', source: 'FoodSafety.gov cold storage chart' },
  { match: /steak|chop|roast|beef|pork|lamb/i, storage: 'Fridge', state: 'raw', min: 3, max: 5, confidence: 'High', source: 'FoodSafety.gov cold storage chart' },
  { match: /berries|strawberr|blueberr|raspberr/i, storage: 'Fridge', state: 'whole', min: 2, max: 5, confidence: 'Low', source: 'General produce estimate' },
  { match: /spinach|lettuce|leafy green/i, storage: 'Fridge', state: 'whole', min: 3, max: 7, confidence: 'Low', source: 'General produce estimate' },
];

const categoryDefaults = {
  Produce: { Fridge: [4, 8], Freezer: [30, 90], Pantry: [2, 5] },
  Dairy: { Fridge: [4, 7], Freezer: [30, 60], Pantry: [1, 3] },
  'Dairy & alternatives': { Fridge: [4, 7], Freezer: [30, 60], Pantry: [1, 3] },
  Protein: { Fridge: [1, 3], Freezer: [30, 90], Pantry: [1, 2] },
  Bakery: { Fridge: [3, 7], Freezer: [30, 90], Pantry: [3, 7] },
  Pantry: { Fridge: [14, 30], Freezer: [30, 90], Pantry: [30, 60] },
  Other: { Fridge: [3, 7], Freezer: [30, 60], Pantry: [3, 7] },
};

export function estimateUseBy({name, category, location = 'Fridge', state = 'whole'}) {
  const normalizedState = state === 'Opened / cut' ? 'opened' : state === 'Cooked / leftovers' ? 'cooked' : state.toLowerCase();
  const rule = rules.find(item => item.match.test(name) && item.storage === location && item.state === normalizedState);
  if (rule) return {...rule, days: Math.round((rule.min + rule.max) / 2), matched: true};

  const [min, max] = categoryDefaults[category]?.[location] || [3, 7];
  const stateFactor = normalizedState === 'opened' || normalizedState === 'cooked' ? 0.65 : 1;
  const boundedMin = Math.max(1, Math.round(min * stateFactor));
  const boundedMax = Math.max(boundedMin, Math.round(max * stateFactor));
  return {
    min: boundedMin,
    max: boundedMax,
    days: Math.round((boundedMin + boundedMax) / 2),
    confidence: 'Low',
    source: 'General category estimate',
    matched: false,
  };
}

export function localDateValue(date = new Date()) {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');
  return `${year}-${month}-${day}`;
}

export function daysFromToday(dateValue) {
  if (!dateValue) return null;
  const [year, month, day] = dateValue.split('-').map(Number);
  const date = new Date(year, month - 1, day);
  const today = new Date();
  today.setHours(0, 0, 0, 0);
  return Math.round((date.getTime() - today.getTime()) / 86400000);
}
