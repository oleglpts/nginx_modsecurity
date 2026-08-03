ARG alpine_version=3.24.1

# Version https://github.com/theonemule/docker-waf/tree/master for Alpine Linux
# modsecurity_version=3.0.14

FROM alpine:${alpine_version} AS build
ARG nginx_version=1.31.3
ARG modsecurity_nginx_version=1.0.4
USER root
RUN addgroup --system --gid 101 nginx && adduser --system -G nginx --no-create-home --home /nonexistent \
    --shell /bin/false --uid 101 nginx && apk upgrade && apk add --no-cache build-base git libtool automake musl-dev \
    autoconf pcre pcre-dev yajl yajl-dev geoip geoip-dev curl curl-dev libxml2 libxml2-dev pcre2 pcre2-dev \
    linux-headers && \
    git clone --recursive https://github.com/SpiderLabs/ModSecurity.git /usr/src/modsecurity && \
    cd /usr/src/modsecurity && ./build.sh && ./configure && make && make install && cd / && \
    curl -L https://github.com/owasp-modsecurity/ModSecurity-nginx/releases/download/v${modsecurity_nginx_version}/ModSecurity-nginx-v${modsecurity_nginx_version}.tar.gz \
    -o ModSecurity-nginx-v${modsecurity_nginx_version}.tar.gz && tar -xzvf ModSecurity-nginx-v${modsecurity_nginx_version}.tar.gz && \
    rm -rf ModSecurity-nginx-v${modsecurity_nginx_version}.tar.gz && mv ModSecurity-nginx-v${modsecurity_nginx_version} ModSecurity-nginx && \
    curl -L https://nginx.org/download/nginx-${nginx_version}.tar.gz \
    -o nginx-${nginx_version}.tar.gz && tar xvzf nginx-${nginx_version}.tar.gz && cd nginx-${nginx_version} && \
    ./configure --with-compat --user=nginx --group=nginx --with-debug --with-file-aio --with-threads \
    --with-http_addition_module --with-http_auth_request_module --with-http_dav_module --with-http_flv_module \
    --with-http_gunzip_module --with-http_gzip_static_module --with-http_mp4_module --with-http_random_index_module \
    --with-http_realip_module --with-http_secure_link_module --with-http_slice_module --with-http_ssl_module \
    --with-http_stub_status_module --with-http_sub_module --with-http_v2_module --with-http_v3_module --with-mail \
    --with-mail_ssl_module --with-stream --with-stream_realip_module --with-stream_ssl_module \
    --with-stream_ssl_preread_module --add-dynamic-module=/ModSecurity-nginx && make && make install

FROM alpine:${alpine_version}
ARG rules_version=4.21.0
COPY --from=build /usr/src/modsecurity/unicode.mapping /usr/local/nginx/conf/
COPY --from=build /usr/local/modsecurity/lib/ /usr/local/modsecurity/lib/
COPY --from=build /usr/local/nginx/ /usr/local/nginx/
RUN addgroup --system --gid 101 nginx && adduser --system -G nginx --no-create-home --home /nonexistent \
    --shell /bin/false --uid 101 nginx && ln -s /usr/local/nginx/sbin/nginx /bin/nginx && \
    mkdir -p /opt/modsecurity/var/audit/ && apk upgrade zlib libssl3 libcrypto3 c-ares && \
    apk add --no-cache libstdc++ pcre2 git curl geoip libxml2 yajl && \
    curl -L https://codeload.github.com/coreruleset/coreruleset/tar.gz/refs/tags/v${rules_version} \
    -o coreruleset-${rules_version}.tar.gz && mkdir -p /usr/src/owasp-modsecurity-crs && \
    tar -xzvf coreruleset-${rules_version}.tar.gz && rm -rf coreruleset-${rules_version}.tar.gz && \
    mv coreruleset-${rules_version}/* -t /usr/src/owasp-modsecurity-crs/ && rm -rf coreruleset-${rules_version} && \
    cp -R /usr/src/owasp-modsecurity-crs/rules/ /usr/local/nginx/conf/  && \
	mv /usr/local/nginx/conf/rules/REQUEST-900-EXCLUSION-RULES-BEFORE-CRS.conf.example  \
    /usr/local/nginx/conf/rules/REQUEST-900-EXCLUSION-RULES-BEFORE-CRS.conf && \
	mv /usr/local/nginx/conf/rules/RESPONSE-999-EXCLUSION-RULES-AFTER-CRS.conf.example \
    /usr/local/nginx/conf/rules/RESPONSE-999-EXCLUSION-RULES-AFTER-CRS.conf && \
	apk del --purge git && chown -R nginx:nginx /usr/local/nginx
COPY nginx.conf /usr/local/nginx/conf/nginx.conf
COPY modsec_includes.conf /usr/local/nginx/conf/modsec_includes.conf
COPY modsecurity.conf /usr/local/nginx/conf/modsecurity.conf
COPY crs-setup.conf /usr/local/nginx/conf/rules/crs-setup.conf
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
USER nginx
