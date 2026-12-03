FROM node:22-alpine
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build
ENV SKIP_DEMO_SEED=1
EXPOSE 3000
CMD ["sh", "-c", "npm run migration:run && npm run seed && node dist/main.js"]
