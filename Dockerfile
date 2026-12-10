FROM node:24-bookworm-slim AS build
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY index.html vite.config.js ./
COPY src ./src
ARG VITE_COMMIT_SHA=local
ARG VITE_BUILD_BRANCH=local
ENV VITE_COMMIT_SHA=$VITE_COMMIT_SHA VITE_BUILD_BRANCH=$VITE_BUILD_BRANCH
RUN npm run build && node -e "require('node:fs').writeFileSync('dist/deployment.json',JSON.stringify({commit:process.env.VITE_COMMIT_SHA,branch:process.env.VITE_BUILD_BRANCH}))"

FROM nginxinc/nginx-unprivileged:stable-alpine AS production
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist /usr/share/nginx/html
EXPOSE 8080
HEALTHCHECK --interval=15s --timeout=3s --start-period=5s --retries=5 CMD wget -q -O - http://127.0.0.1:8080/healthz || exit 1
