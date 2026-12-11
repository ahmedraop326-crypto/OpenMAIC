# syntax=docker/dockerfile:1



FROM node:22-alpine AS base

ARG ALPINE_MIRROR=""

ARG NPM_REGISTRY=""

RUN if [ -n "$ALPINE_MIRROR" ]; then sed -i "s|dl-cdn.alpinelinux.org|$ALPINE_MIRROR|g" /etc/apk/repositories; fi && apk add --no-cache libc6-compat

RUN npm_registry="$NPM_REGISTRY"; while [ "${npm_registry%/}" != "$npm_registry" ]; do npm_registry="${npm_registry%/}"; done; if [ -n "$npm_registry" ]; then export COREPACK_NPM_REGISTRY="$npm_registry"; fi && corepack enable && corepack prepare pnpm@10.28.0 --activate

WORKDIR /app



FROM base AS deps

ARG NPM_REGISTRY

RUN apk add --no-cache python3 build-base g++ cairo-dev pango-dev jpeg-dev giflib-dev librsvg-dev

COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./

COPY packages/ ./packages/

COPY scripts/ ./scripts/

RUN --mount=type=cache,id=pnpm-store,target=/root/.local/share/pnpm/store npm_registry="$NPM_REGISTRY"; while [ "${npm_registry%/}" != "$npm_registry" ]; do npm_registry="${npm_registry%/}"; done; if [ -n "$npm_registry" ]; then pnpm config set registry "$npm_registry"; fi && pnpm install --frozen-lockfile --ignore-scripts



FROM base AS builder

ARG ALLOWED_FRAME_ANCESTORS

ARG INTERACTIVE_ASSET_BASE_URL

ARG NEXT_PUBLIC_MAIC_EDITOR_ENABLED

ARG NEXT_PUBLIC_PI_CHAT_ENABLED

ARG NEXT_PUBLIC_COURSEWARE_REFERENCE_ENABLED

ARG NEXT_PUBLIC_SHOW_VOCATIONAL_TEST_UI

ARG NEXT_PUBLIC_ENABLE_VIDEO_EXPORT

ARG NEXT_PUBLIC_VIDEO_EXPORT_CTA_DESTINATION

ARG NEXT_PUBLIC_ENABLE_PPTX_IMPORT

ARG NEXT_PUBLIC_WORKBENCH_ENABLED

ARG NEXT_PUBLIC_PRO_WORKBENCH_ENABLED

ENV ALLOWED_FRAME_ANCESTORS=$ALLOWED_FRAME_ANCESTORS

ENV INTERACTIVE_ASSET_BASE_URL=$INTERACTIVE_ASSET_BASE_URL

ENV NEXT_PUBLIC_MAIC_EDITOR_ENABLED=$NEXT_PUBLIC_MAIC_EDITOR_ENABLED

ENV NEXT_PUBLIC_COURSEWARE_REFERENCE_ENABLED=$NEXT_PUBLIC_COURSEWARE_REFERENCE_ENABLED

ENV NEXT_PUBLIC_SHOW_VOCATIONAL_TEST_UI=$NEXT_PUBLIC_SHOW_VOCATIONAL_TEST_UI

ENV NEXT_PUBLIC_ENABLE_VIDEO_EXPORT=$NEXT_PUBLIC_ENABLE_VIDEO_EXPORT

ENV NEXT_PUBLIC_VIDEO_EXPORT_CTA_DESTINATION=$NEXT_PUBLIC_VIDEO_EXPORT_CTA_DESTINATION

ENV NEXT_PUBLIC_ENABLE_PPTX_IMPORT=$NEXT_PUBLIC_ENABLE_PPTX_IMPORT

ENV NEXT_PUBLIC_WORKBENCH_ENABLED=$NEXT_PUBLIC_WORKBENCH_ENABLED

ENV NEXT_PUBLIC_PRO_WORKBENCH_ENABLED=$NEXT_PUBLIC_PRO_WORKBENCH_ENABLED

COPY --from=deps /app/node_modules ./node_modules

COPY --from=deps /app/packages ./packages

COPY . .

RUN NODE_OPTIONS=--max-old-space-size=1024 pnpm run build:packages

RUN NODE_OPTIONS=--max-old-space-size=4096 pnpm build



FROM node:22-alpine AS runner

ARG ALPINE_MIRROR=""

WORKDIR /app

ENV NODE_ENV=production

ENV HOSTNAME=0.0.0.0

ENV PORT=3000

RUN if [ -n "$ALPINE_MIRROR" ]; then cp /etc/apk/repositories /tmp/apk.repositories; sed -i "s|dl-cdn.alpinelinux.org|$ALPINE_MIRROR|g" /etc/apk/repositories; fi && apk add --no-cache libc6-compat cairo pango jpeg giflib librsvg && if [ -n "$ALPINE_MIRROR" ]; then mv /tmp/apk.repositories /etc/apk/repositories; fi

RUN addgroup --system --gid 1001 nodejs && adduser --system --uid 1001 nextjs

COPY --from=builder /app/public ./public

COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./

COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static

RUN mkdir -p /app/data && chown -R nextjs:nodejs /app/data

USER nextjs

EXPOSE 3000

CMD ["node", "--experimental-async-context-frame", "server.js"]

