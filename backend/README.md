# Money Manager Backend API

Node.js + TypeScript backend using NestJS and MongoDB for the Money Manager project.

## Stack

- Framework: NestJS
- Database: MongoDB with Mongoose
- Auth: JWT access + refresh tokens
- Validation: class-validator + class-transformer
- Security: helmet + throttler
- API Docs: Swagger
- Package manager: pnpm

## Setup

1. Install dependencies:

```bash
pnpm install
```

2. Create env file:

```bash
cp .env.example .env
```

3. Run in development:

```bash
pnpm run start:dev
```

## Environment Variables

Use the variables from `.env.example`.

Required values:

- `PORT`
- `MONGODB_URI`
- `JWT_ACCESS_SECRET`
- `JWT_REFRESH_SECRET`

Optional values:

- `JWT_ACCESS_TTL_SECONDS` (default `900`)
- `JWT_REFRESH_TTL_SECONDS` (default `604800`)
- `CORS_ORIGIN`
- `ALLOW_DEMO_SEED` (`true` to allow demo seed endpoint/script)
- `DEMO_USER_NAME`
- `DEMO_USER_EMAIL`
- `DEMO_USER_PASSWORD`

## API Base URL

- Local base URL: `http://localhost:3000/api`
- Swagger docs: `http://localhost:3000/api/docs`

## Implemented Modules

### Auth

- `POST /auth/signup`
- `POST /auth/login`
- `POST /auth/refresh`
- `POST /auth/logout`
- `POST /auth/logout-all`
- `GET /auth/me`

### Categories

- `POST /categories`
- `GET /categories`
- `GET /categories/:id`
- `PATCH /categories/:id`
- `DELETE /categories/:id`

### Transactions

- `POST /transactions`
- `GET /transactions`
- `GET /transactions/:id`
- `PATCH /transactions/:id`
- `DELETE /transactions/:id`

Supported query params for `GET /transactions`:

- `type`
- `categoryId`
- `startDate`
- `endDate`
- `page`
- `limit`

### Budgets

- `POST /budgets`
- `GET /budgets`
- `GET /budgets/:id`
- `PATCH /budgets/:id`
- `DELETE /budgets/:id`
- `GET /budgets/:id/summary`

### Seed

- `POST /seed/demo?replaceExisting=true|false` (development-only when `ALLOW_DEMO_SEED=true`)

Demo defaults:

- email: `akash@gmail.com`
- password: `123456`
- name: `Abdur Rahman Akash`

## Quality Commands

```bash
pnpm run lint
pnpm run build
pnpm run test
pnpm run test:e2e
```

## Demo Seed Command

```bash
pnpm run seed:demo
pnpm run seed:demo -- --replace
```

## Postman

- Collection: `postman/money-manager.postman_collection.json`
- Environment: `postman/money-manager.local.postman_environment.json`
