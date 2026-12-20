FROM node:22-bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY package.json ./
RUN npm install --omit=dev

COPY server.mjs ./
RUN mkdir -p /app/auth_info

EXPOSE 3100
CMD ["node", "server.mjs"]
