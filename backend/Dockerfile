FROM node:22-bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ffmpeg fontconfig fonts-dejavu-core fonts-dejavu-extra fonts-lato fonts-liberation fonts-croscore fonts-crosextra-carlito fonts-crosextra-caladea fonts-linuxlibertine fonts-urw-base35 fonts-noto-core fonts-noto-extra fonts-noto-color-emoji fonts-noto-mono fonts-sil-gentium fonts-sil-gentium-basic && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY package.json ./
RUN npm install --omit=dev
COPY src ./src
COPY migrations ./migrations
RUN mkdir -p /var/lib/pixcut/media /var/lib/pixcut/render && useradd -r -u 10001 -g nogroup pixcut && chown -R pixcut:nogroup /app /var/lib/pixcut
ENV PORT=8080 MEDIA_DIR=/var/lib/pixcut/media RENDER_DIR=/var/lib/pixcut/render
USER pixcut
EXPOSE 8080
CMD ["npm","start"]
