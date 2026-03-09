db = db.getSiblingDB('kfp_main');

db.createCollection('plans');
db.createCollection('tenants');
db.createCollection('users');
db.createCollection('memberships');

db.plans.insertMany([
  { _id: "free", name: "Free", priceMonthly: 0, features: ["Up to 1 tenant"] },
  { _id: "business", name: "Business", priceMonthly: 19, features: ["Up to 3 tenants"] },
  { _id: "pro", name: "Pro", priceMonthly: 49, features: ["Up to 5 tenants"] }
]);

db.users.createIndex({ email: 1 }, { unique: true });
db.tenants.createIndex({ slug: 1 }, { unique: true });
db.memberships.createIndex({ userId: 1, tenantId: 1 }, { unique: true });
