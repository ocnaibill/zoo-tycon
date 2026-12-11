# Imagem do Refúgio do Cerrado jogável no navegador.
# Etapa 1 exporta o jogo com o Godot padrão (headless); etapa 2 serve os arquivos com nginx.
# Build (na raiz do repositório): docker build -f web/Dockerfile -t refugio-do-cerrado-web .

FROM debian:bookworm-slim AS exportar
ARG GODOT_VERSAO=4.7.2
ARG TARGETARCH
RUN apt-get update \
	&& apt-get install -y --no-install-recommends ca-certificates curl unzip python3 rsync libfontconfig1 \
	&& rm -rf /var/lib/apt/lists/*
RUN case "$TARGETARCH" in arm64) ARQ=arm64 ;; *) ARQ=x86_64 ;; esac \
	&& curl -fsSL -o /tmp/godot.zip \
		"https://github.com/godotengine/godot/releases/download/${GODOT_VERSAO}-stable/Godot_v${GODOT_VERSAO}-stable_linux.${ARQ}.zip" \
	&& unzip -q /tmp/godot.zip -d /opt/godot && rm /tmp/godot.zip \
	&& ln -s "/opt/godot/Godot_v${GODOT_VERSAO}-stable_linux.${ARQ}" /usr/local/bin/godot
COPY web/baixar_template_web.py /opt/
RUN python3 -I /opt/baixar_template_web.py "${GODOT_VERSAO}" /opt/templates
WORKDIR /src
COPY . .
RUN GODOT=godot SAIDA=/site \
	TEMPLATE_WEB="/opt/templates/${GODOT_VERSAO}.stable/web_nothreads_release.zip" \
	bash web/exportar.sh
# comprime uma vez aqui (gzip_static no nginx), em vez de a cada requisição
RUN find /site -type f \( -name '*.wasm' -o -name '*.pck' -o -name '*.js' -o -name '*.html' \) \
	-exec gzip -9 -k {} \;

FROM nginx:1.27-alpine
COPY web/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=exportar /site /usr/share/nginx/html
EXPOSE 80
