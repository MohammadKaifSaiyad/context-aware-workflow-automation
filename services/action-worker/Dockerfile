FROM node:20-alpine AS deps
WORKDIR /app
COPY package.json ./
RUN npm install --omit=dev

FROM node:20-alpine AS runner
WORKDIR /app

RUN addgroup -S app && adduser -S app -G app

COPY --from=deps /app/node_modules ./node_modules
COPY . .

USER app

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD node -e "const net=require('net');const h=process.env.REDIS_URL||'redis://redis:6379';const u=new URL(h);net.createConnection(+u.port||6379,u.hostname).on('connect',()=>process.exit(0)).on('error',()=>process.exit(1))"

CMD ["node", "worker.js"]
