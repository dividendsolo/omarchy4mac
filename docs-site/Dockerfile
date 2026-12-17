FROM node:24-bookworm-slim AS build
WORKDIR /app

COPY package.json package-lock.json ./
RUN --mount=type=cache,target=/root/.npm npm ci --ignore-scripts

ENV NODE_ENV=production
COPY . .
RUN npm run build

FROM nginx:1.29-alpine AS runtime
ENV NGINX_ENVSUBST_FILTER=ANALYTICS_
COPY nginx/default.conf /etc/nginx/templates/default.conf.template
COPY --from=build /app/out /usr/share/nginx/html
EXPOSE 80
