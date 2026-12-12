# Final Project DevOps Bootcamp — Akbar

## URL

- App: **https://app.akbarnaz-profile.my**
- Monitoring (Grafana): **https://monitoring.akbarnaz-profile.my**
- Dokumentasi: **https://docs.akbarnaz-profile.my**
- Repo: **https://github.com/akbar-nazli5432/devops-bootcamp-project**
- Sumber app Ship: **https://github.com/Infratify/ship**

## Gambaran

Project ini deploy app **Ship** ke AWS menggunakan:

- **Terraform** — bina VPC, subnet, security group, EC2, IAM, ECR dan S3 backend.
- **Ansible** — install Docker, bina image, push ke ECR dan jalankan container.
- **Docker** — app dibungkus dalam container (nginx).
- **Prometheus + Grafana** — pantau CPU, memori dan disk server.
- **Cloudflare** — DNS, HTTPS dan Tunnel untuk Grafana.
- **SSM Session Manager** — masuk ke server private tanpa SSH dari internet.

## Diagram ringkas

```text
Internet
   |
   v
Cloudflare (DNS + Tunnel)
   |
   v
devops-vpc 10.0.0.0/24
|
+-- Public subnet 10.0.0.0/25
|      |
|      +-- Web server 10.0.0.5  (app :80, node_exporter :9100)
|      +-- NAT Gateway + Internet Gateway
|
+-- Private subnet 10.0.0.128/25
       |
       +-- Ansible controller 10.0.0.135
       +-- Monitoring server 10.0.0.136  (Prometheus + Grafana)
```

Aliran kerja:

1. Controller bina image dan **push** ke ECR.
2. Web server **pull** image dari ECR dan jalankan container.
3. Prometheus scrape `10.0.0.5:9100`.
4. Grafana dibuka melalui Cloudflare Tunnel (tiada port masuk).

## Struktur folder

```text
.
├── terraform/     # infra AWS
├── ansible/       # playbook dan config
├── app/           # kod app Ship + Dockerfile
├── docs/          # dokumentasi dan screenshot
└── README.md
```

## Cara deploy (langkah demi langkah)

### 1. Prasyarat

- AWS CLI sudah login (`aws sts get-caller-identity`).
- Session Manager plugin untuk `aws ssm start-session`.
- Terraform >= 1.10.
- Bucket S3 `devops-bootcamp-terraform-akbar` sudah wujud.
- Repo ini sudah di-push ke GitHub.

### 2. Bina infra dengan Terraform

```bash
cd terraform
terraform init
terraform plan
terraform apply
```

Selepas siap, tengok output:

```bash
terraform output
```

- `web_public_ip` — Elastic IP untuk DNS
- `instance_ids` — ID untuk SSM
- `ecr_url` — alamat repository ECR

### 3. Masuk ke Ansible controller

Controller tiada SSH dari internet. Masuk guna SSM:

```bash
aws ssm start-session --target <controller-id> --region ap-southeast-1
```

### 4. Jalankan Ansible dari controller

```bash
cd ~/devops-bootcamp-project/ansible
ansible-galaxy install -r requirements.yml
ansible all -m ping
ansible-playbook site.yml
```

`site.yml` akan jalankan:

1. `docker.yml` — install Docker.
2. `deploy-app.yml` — bina image, push ke ECR, deploy ke web server.
3. `monitoring.yml` — node_exporter, Prometheus, Grafana dan Cloudflare Tunnel.

### 5. Secret untuk monitoring

Fail `ansible/group_vars/monitoring/vault.yml` **tidak disimpan di GitHub**.
Cipta fail itu di controller:

```yaml
grafana_admin_password: "password-anda"
cloudflare_tunnel_token: "token-tunnel-anda"
```

Kalau fail di-encrypt dengan Ansible Vault, jalankan:

```bash
ansible-playbook site.yml --ask-vault-pass
```

### 6. Buka app

- App: https://app.akbarnaz-profile.my
- Grafana: https://monitoring.akbarnaz-profile.my

## Monitoring

- **node_exporter** berjalan di web server pada port `9100`.
- **Prometheus** scrape `10.0.0.5:9100` setiap 15 saat.
- **Grafana** guna Prometheus sebagai datasource.
- Port `3000` dan `9090` **tidak dibuka** ke internet.
- Grafana hanya boleh diakses melalui **Cloudflare Tunnel**.

## Screenshot

Semua bukti ada dalam folder `docs/images/`:

| Fail | Bukti |
|---|---|
| `01-s3-bucket.png` | S3 bucket + versioning |
| `02-vpc.png` | VPC, subnet, route table, IGW, NGW |
| `03-security-groups.png` | Security group public |
| `03-security-groups-private.png` | Security group private |
| `04-ec2.png` | Tiga server + IP + IAM profile |
| `05-ansible-ping.png` | `ansible all -m ping` |
| `06-ansible-docker.png` | `docker ps` (ship-app + node-exporter) |
| `07-ecr.png` | Image dalam ECR |
| `08-idempotent.png` | Run kedua `changed=0` |
| `08-app-running.png` | App berjalan |
| `11-grafana-dashboard.png` | Dashboard Grafana |
| `11-cloudflare-tunnels.png` | Tunnel healthy |
| `12-prometheus-targets.png` | Prometheus: kedua-dua target UP (`up` = 1) |
| `13-cloudflare-dns.png` | Rekod DNS: app (A, proxied), monitoring (tunnel), docs (CNAME ke GitHub Pages) |
| `14-app-https.png` | App melalui HTTPS |
| `15-monitoring-not-public.png` | Port 3000/9090 tidak boleh diakses dari IP awam; Grafana hanya melalui tunnel |

Dokumentasi bergambar: **https://docs.akbarnaz-profile.my**

## Troubleshooting

**`ansible all -m ping` gagal**

- Pastikan playbook dijalankan dari controller, bukan laptop.
- Semak security group membenarkan port 22 dari `10.0.0.0/24`.
- Semak private key di `~/.ssh/id_ed25519`.

**Docker perlu `sudo`**

- Log keluar dan masuk semula selepas user ditambah ke group `docker`.

**App tidak keluar**

```bash
docker ps
docker logs ship-app
```

- Semak security group port 80 dari `0.0.0.0/0`.

**Grafana tidak boleh dibuka**

```bash
docker ps | grep cloudflared
docker logs <cloudflared-container>
```

- Semak `TUNNEL_TOKEN` dalam `.env`.

**Prometheus target DOWN**

- Semak node_exporter di web server: `curl localhost:9100/metrics`.
- Semak port 9100 hanya dibuka untuk `10.0.0.136/32`.

**Terraform state lock**

```bash
terraform force-unlock <lock-id>
```

## Kos dan cleanup

Untuk elak caj, padam semua resource selepas siap:

```bash
cd terraform
terraform destroy
```

## Nota keselamatan

- Tiada SSH dari internet. Server private diakses melalui SSM.
- Web server hanya boleh **pull** image dari ECR.
- Controller boleh **push** image ke ECR.
- Monitoring hanya ada akses SSM.
- Password dan token disimpan di luar Git.
