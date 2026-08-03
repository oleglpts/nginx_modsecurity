# nginx_modsecurity

- Web Application Firewall (WAF) built on ModSecurity and NGINX
- Clone https://github.com/theonemule/docker-waf/tree/master for Alpine Linux
- Build: \
    `$ docker login && docker build --build-arg alpine_version={apline_version}` \\\
    `--build-arg nginx_version={nginx_version}` \\\
    `--build-arg modsecurity_nginx_version={modsecurity_nginx_version}` \\\
    `--build-arg rules_version={rules_version}` \\\
    `-f Dockerfile --provenance "mode=max" --sbom=true --no-cache` \\\
    `--push -t slacktomcat/nginx_modsecurity:{apline_version}-{nginx_version}-{modsecurity_nginx_version}-{rules_version}-{revision} .`
- Run: \
  `docker run` \\\
  `-v /path/to/nginx.conf:/usr/local/nginx/conf/nginx.conf` \\\
  `-v /path/to/modsecurity.conf:/usr/local/nginx/conf/modsecurity.conf` \\\
  `-v /path/to/modsec_includes.conf:/usr/local/nginx/conf/modsec_includes.conf` \\\
  `-v /path/to/crs-setup.conf:/usr/local/nginx/conf/rules/crs-setup.conf` \\\
  slacktomcat/nginx_modsecurity:{tag}

### **WARNING:**
- **By default, it operates in "detection only" mode**
- **To enable real protection, change the SecRuleEngine parameter value from DetectionOnly to On
in the modsecurity.conf file**

### Install cosign v2.6.1 (or set COSIGN_OCI_EXPERIMENTAL=0) for signing and check signature
- Cleaning image: \
  `$ cosign clean slacktomcat/alpine_drogon@{index_digest}`
- Image signing: \
  `$ docker login && cosign sign --key ~/.cosign/cosign.key slacktomcat/alpine_drogon@{index_digest}`
- Verify signature: \
  `$ cosign verify --key ~/.cosign/cosign.pub slacktomcat/alpine_drogon@{index_digest} | jq`
- Create BOM attestation for docker < 29.0:
  `$ syft slacktomcat/alpine_drogon@{index_digest} -o spdx-json > ./att.json`
  `$ docker login && cosign attest --type spdxjson --predicate ./att.json --key ~/.cosign/cosign.key` \\\
         `slacktomcat/alpine_drogon@index_digest`
- Create Provenance attestation for docker < 29.0: \
  `$ cosign attest --key ~/.cosign/cosign.key --type slsaprovenance --predicate provenance.json` \\\
         `slacktomcat/alpine_drogon@{index_digest}`
- Checking image tree: \
  `$ cosign tree slacktomcat/alpine_drogon@{index_digest}`
- Verify attestations signatures: \
  `$ cosign download attestation slacktomcat/alpine_drogon@{index_digest}  |  jq -r .payload | base64 -d  | jq .predicate` \
  `$ cosign verify-attestation --key ~/.cosign/cosign.pub --type spdxjson slacktomcat/alpine_drogon@{index_digest}  |`  \\\
         `jq -r .payload |  base64 -d | jq .predicate` \
  `cosign verify-attestation --key ~/.cosign/cosign.pub --type slsaprovenance slacktomcat/alpine_drogon@{index_digest}  | jq`
- See https://edu.chainguard.dev/open-source/sigstore/cosign/how-to-sign-an-sbom-with-cosign/
