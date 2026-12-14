const fs = require('fs');
const path = require('path');
const seed = require('./seed_firestore_data');

const indexFile = path.join(
  __dirname,
  '..',
  'firestore.indexes.json',
);
const indexes = JSON.parse(fs.readFileSync(indexFile, 'utf8'));

const expected = {
  destinations: ['status', 'provinceId', 'categoryId'],
  reviews: ['destinationId', 'status', 'createdAt'],
  orders: ['userId', 'createdAt'],
  notifications: ['userId', 'createdAt'],
  tickets: ['status', 'destinationId'],
  destinationImages: ['destinationId', 'sortOrder'],
};

for (const [collection, fields] of Object.entries(expected)) {
  const match = indexes.indexes.find(
    index =>
      index.collectionGroup === collection &&
      index.fields.map(field => field.fieldPath).join(',') ===
        fields.join(','),
  );
  if (!match) {
    throw new Error(`Missing index: ${collection}`);
  }
}

if (seed.provinces.length < 10 || seed.provinces.length > 15) {
  throw new Error('Province count must be 10-15');
}
if (seed.categories.length < 5 || seed.categories.length > 8) {
  throw new Error('Category count must be 5-8');
}
if (seed.destinations.length !== 20) {
  throw new Error('Destination count must be 20');
}
for (const destination of seed.destinations) {
  if (destination.images.length < 3 || destination.images.length > 5) {
    throw new Error(`Invalid image count: ${destination.id}`);
  }
  const province = seed.provinces.find(
    item => item.id === destination.provinceId,
  );
  if (!province || destination.region !== province.region) {
    throw new Error(
      `Province/region mismatch: ${destination.id}`,
    );
  }
}
if (seed.tickets.length !== seed.destinations.length * 2) {
  throw new Error('Each destination must have ADULT and CHILD');
}
if (seed.vouchers.length !== 5) {
  throw new Error('Voucher count must be 5');
}

console.log('G10_INDEX_AND_SEED_CHECK_PASS');
