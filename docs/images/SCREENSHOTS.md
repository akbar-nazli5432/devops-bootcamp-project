# Senarai Screenshot

Semua gambar di bawah disimpan dalam folder `docs/images/` dan digunakan oleh `docs/index.html`.

| Fail | Bukti | Status |
|---|---|---|
| `01-s3-bucket.png` | S3 bucket dan versioning | Ada |
| `01-s3-bucket2-2.png` | Gambar tambahan S3 | Ada (tidak digunakan) |
| `02-vpc.png` | VPC, subnet, route table, IGW, NGW | Ada |
| `03-security-groups.png` | Security group public | Ada |
| `03-security-groups-private.png` | Security group private | Ada |
| `04-ec2.png` | Tiga server EC2, IP dan IAM profile | Ada |
| `05-ansible-ping.png` | `ansible all -m ping` | Ada |
| `06-ansible-docker.png` | Docker dipasang melalui Ansible | Ada |
| `07-ecr.png` | Image dalam ECR | Ada |
| `08-idempotent.png` | Run kedua `changed=0` | Ada |
| `08-app-running.png` | App berjalan di browser | Ada |
| `11-grafana-dashboard.png` | Dashboard Grafana | Ada |
| `11-cloudflare-tunnels.png` | Cloudflare Tunnel healthy | Ada |
| `13-cloudflare-dns.png` | DNS A record ke Elastic IP | Ada |
| `14-app-https.png` | DNS tunnel CNAME untuk monitoring | Ada |

## Gambar yang belum ada

Ambil screenshot ini dan simpan dengan nama di atas:

- `06-docker-ps.png` — output `docker ps` di web server.
- `10-prometheus-targets.png` — halaman `/targets` Prometheus, kedua-dua target UP.
- `12-not-public.png` — `curl` atau ujian port yang gagal ke server monitoring.

Selepas tambah gambar, kemas kini `docs/index.html` supaya nama fail sepadan.
