FROM node:22-alpine
WORKDIR /app
RUN corepack enable
COPY . .
RUN pnpm install --no-frozen-lockfile
ENV PORT=3000
EXPOSE 3000
CMD ["pnpm","start"]
