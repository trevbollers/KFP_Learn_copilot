#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="kfp"

echo "🔧 Creating project root: ${PROJECT_ROOT}"
mkdir -p "${PROJECT_ROOT}"
cd "${PROJECT_ROOT}"

############################################################
# 1. WEB: Next.js + Tailwind in /web
############################################################
echo "⚡ Initializing Next.js (TS + Tailwind) in /web..."

mkdir -p web
cd web

# must run create-next-app in empty directory
npx create-next-app@latest . \
  --ts \
  --tailwind \
  --eslint \
  --app \
  --no-src-dir \
  --import-alias "@/*" \
  --use-npm

echo "🌈 Next.js scaffolded."

# Add Dockerfile for Next.js
cat <<'EOF' > Dockerfile
FROM node:20-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm install

FROM node:20-alpine AS builder
WORKDIR /app
COPY . .
COPY --from=deps /app/node_modules ./node_modules
RUN npm run build

FROM node:20-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production
ENV PORT=3000
EXPOSE 3000

COPY --from=builder /app/.next ./.next
COPY --from=builder /app/public ./public
COPY --from=builder /app/package.json ./package.json
COPY --from=builder /app/node_modules ./node_modules

CMD ["npm", "start"]
EOF

cat <<EOF > .env.local.example
NEXT_PUBLIC_API_BASE_URL=http://localhost:5000
EOF

cd ..

############################################################
# 2. API: ASP.NET Core in /api/KfpApi (FORCE .NET 8)
############################################################
echo "📡 Creating C# API skeleton in /api/KfpApi (using .NET 8)..."

mkdir -p api
cd api

# THIS IS THE FIX — forcing the project to use net8.0
dotnet new webapi -n KfpApi --framework "net8.0" --no-https

cd KfpApi

rm -rf Controllers WeatherForecast.cs 2>/dev/null || true

mkdir -p Models DTOs

cat <<EOF > Models/User.cs
namespace KfpApi.Models {
    public record User(string Id, string Email, string PasswordHash);
}
EOF

cat <<EOF > Models/Tenant.cs
namespace KfpApi.Models {
    public record Tenant(string Id, string Name, string Slug, string PlanId);
}
EOF

cat <<EOF > Models/Plan.cs
namespace KfpApi.Models {
    public record Plan(string Id, string Name, decimal PriceMonthly, string[] Features);
}
EOF

cat <<EOF > Models/Membership.cs
namespace KfpApi.Models {
    public record Membership(string Id, string UserId, string TenantId, string Role);
}
EOF

cat <<EOF > DTOs/AuthDtos.cs
namespace KfpApi.DTOs {
    public record RegisterRequest(string Email, string Password, string TenantName, string TenantSlug, string PlanId);
    public record LoginRequest(string Email, string Password);
}
EOF

# API Dockerfile
cat <<'EOF' > Dockerfile
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build
WORKDIR /src

COPY *.csproj ./
RUN dotnet restore

COPY . .
RUN dotnet publish -c Release -o /app/publish

FROM mcr.microsoft.com/dotnet/aspnet:8.0 AS runtime
WORKDIR /app

COPY --from=build /app/publish .

EXPOSE 8080
ENTRYPOINT ["dotnet", "KfpApi.dll"]
EOF

echo "✔ API ready with .NET 8 + Dockerfile."

cd ../../

############################################################
# 3. INFRA: docker-compose + Mongo
############################################################
echo "🐳 Setting up docker-compose and mongo-init in /infra ..."

mkdir -p infra

cat <<EOF > infra/docker-compose.yml
version: "3.9"

services:
  mongo:
    image: mongo:7
    container_name: kfp-mongo
    restart: unless-stopped
    ports:
      - "27017:27017"
    environment:
      MONGO_INITDB_ROOT_USERNAME: root
      MONGO_INITDB_ROOT_PASSWORD: example
      MONGO_INITDB_DATABASE: kfp_main
    volumes:
      - mongo-data:/data/db
      - ./mongo-init.js:/docker-entrypoint-initdb.d/mongo-init.js:ro

  api:
    build: ../api/KfpApi
    container_name: kfp-api
    restart: unless-stopped
    depends_on:
      - mongo
    environment:
      ASPNETCORE_ENVIRONMENT: Development
      MONGO_CONNECTION_STRING: "mongodb://root:example@mongo:27017"
      MONGO_DATABASE_NAME: "kfp_main"
      JWT_SECRET: "super-dev-secret"
      JWT_ISSUER: "kfp-api"
      JWT_AUDIENCE: "kfp-clients"
    ports:
      - "5000:8080"

  web:
    build: ../web
    container_name: kfp-web
    restart: unless-stopped
    depends_on:
      - api
    environment:
      NEXT_PUBLIC_API_BASE_URL: "http://localhost:5000"
    ports:
      - "3000:3000"

volumes:
  mongo-data:
EOF

cat <<'EOF' > infra/mongo-init.js
db = db.getSiblingDB('kfp_main');

db.createCollection('plans');
db.createCollection('tenants');
db.createCollection('users');
db.createCollection('memberships');

db.plans.insertMany([
  { _id: "free", name: "Free", priceMonthly: 0, features: ["Up to 1 tenant"] },
  { _id: "pro", name: "Pro", priceMonthly: 49, features: ["Up to 5 tenants"] }
]);

db.users.createIndex({ email: 1 }, { unique: true });
db.tenants.createIndex({ slug: 1 }, { unique: true });
db.memberships.createIndex({ userId: 1, tenantId: 1 }, { unique: true });
EOF

############################################################
# 4. .gitignore + .env.example
############################################################
echo "📄 Writing root .gitignore and .env.example ..."

cat <<EOF > .gitignore
# Env
.env
.env.*
/infra/mongo-data

# Node
/web/node_modules
/web/.next

# .NET
/api/KfpApi/bin
/api/KfpApi/obj
/api/KfpApi/.vs
EOF

cat <<EOF > .env.example
JWT_SECRET=super-dev-secret
MONGO_CONNECTION_STRING=mongodb://root:example@mongo:27017
MONGO_DATABASE_NAME=kfp_main
NEXT_PUBLIC_API_BASE_URL=http://localhost:5000
EOF

echo ""
echo "🎉 CLEAN, WORKING KFP SCAFFOLD GENERATED SUCCESSFULLY"
echo ""
echo "➡️  To run:"
echo "cd kfp/infra"
echo "docker-compose up --build"
echo ""
echo "API available at: http://localhost:5000"
echo "Web available at: http://localhost:3000"
echo "put init-program.sh in /api/KfpApi and run it to complete API setup (MongoContext, Program.cs)"