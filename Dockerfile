FROM node:18-alpine AS base

# Install dependencies only when needed
FROM base AS deps
RUN apk add --no-cache libc6-compat
WORKDIR /app

COPY package.json package-lock.json* ./
RUN npm ci

# Rebuild the source code only when needed
FROM base AS builder
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .

# Generate prisma
# Pin the CLI to the @prisma/client version (an unpinned npx would fetch Prisma 7)
RUN npx --yes prisma@6.9.0 generate

RUN npm run build

# One-shot image that applies pending Prisma migrations, then exits
# Build/run with: docker compose run --rm migrate  (or let `app` depend on it)
FROM base AS migrate
WORKDIR /app
RUN npm install --no-save --no-package-lock prisma@6.9.0
COPY prisma ./prisma
CMD ["npx", "prisma", "migrate", "deploy"]

# Production image, copy all the files and run next
# (kept as the last stage so a plain `docker build` still produces the app image)
FROM base AS runner
WORKDIR /app

ENV NODE_ENV=production

COPY --from=builder /app/public ./public

# Automatically leverage output traces to reduce image size
# https://nextjs.org/docs/advanced-features/output-file-tracing
COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static

# Application will run as root by default
EXPOSE 3000

ENV PORT=3000

# server.js is created by next build from the standalone output
# https://nextjs.org/docs/pages/api-reference/config/next-config-js/output
ENV HOSTNAME="0.0.0.0"
CMD ["node", "server.js"]