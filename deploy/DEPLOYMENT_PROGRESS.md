# Tiến độ triển khai D5 — bàn giao ngày mai

Cập nhật: 23/12/2026 (theo phiên làm việc). Tài liệu này không chứa mật khẩu, token, private key hoặc giá trị secrets.

## Đã hoàn thành và xác nhận PASS

- Production được triển khai trên VPS, dùng project Compose `d5-barracks` và external volume `d5-barracks-mysql-data`. Không reset/xóa volume hoặc database; staging vẫn còn.
- Production FE/BE/MySQL đã chạy. Các kiểm tra gần nhất: FE và BE healthy; backend `/api/v1/health` trả 200; HTTPS homepage trả 200; `/api/v1/auth/me` khi chưa xác thực trả 401.
- Google Sign-In được sửa trực tiếp trên production: FE image được build với `VITE_GOOGLE_CLIENT_ID` lấy từ cấu hình local hiện có; BE production nhận `GOOGLE_CLIENT_ID`; kiểm tra bundle đang phục vụ có Client ID mà không ghi giá trị vào output. `/login` và `/account/security` trả 200.
- Giữ nguyên chính sách Google: chỉ tài khoản Google đã liên kết với tài khoản nội bộ đang hoạt động được đăng nhập; liên kết cần xác thực tài khoản hiện tại; Google không cấp role/unit.
- Người dùng trực tiếp xác nhận production login và Google Sign-In hoạt động bình thường.
- Mật khẩu tài khoản `admin` production được cập nhật theo `INITIAL_ADMIN_PASSWORD` local bằng bcrypt của ứng dụng; kiểm thử login production trả HTTP 200. Không thay đổi role, unit hay liên kết Google.
- DB migration và seed ban đầu đã thực hiện trước đó trên đúng DB production. Không chạy lại seed khi đổi mật khẩu admin.
- Security static suite đã được chạy lại: 24/24 (phase10 guard 12/12, rate limits 6/6, static 6/6). Đây không phải runtime coverage đầy đủ cho JWT/RBAC/cross-unit.
- Đã tạo/build image FE có Google Client ID, chuyển image lên VPS và cập nhật riêng FE. Compose production đã được cập nhật để chuyển `GOOGLE_CLIENT_ID` và `DB_ALLOW_PUBLIC_KEY_RETRIEVAL` vào BE.

## Trạng thái production cuối phiên

- Domain: `https://quanlydoanhtraid5.duckdns.org`; người dùng xác nhận đăng nhập và Google Sign-In hoạt động.
- Production stack: `d5-barracks`; volume giữ nguyên `d5-barracks-mysql-data`.
- Staging vẫn tồn tại, không bị xóa.
- Sau thao tác cập nhật mật khẩu admin, không có yêu cầu hay thay đổi deploy nào khác. Theo yêu cầu người dùng, giữ nguyên production đang chạy; không restart, sửa tiếp hay thao tác dữ liệu.
- Đã từng thay đổi DB/JWT credentials trong phiên trước và phát sinh reconnect failure do thiếu `DB_ALLOW_PUBLIC_KEY_RETRIEVAL`; Compose đã được bổ sung cờ và backend sau đó healthy. Tuy nhiên, chưa hoàn tất kiểm toán/kiểm chứng độc lập trạng thái xoay toàn bộ credential cũ. Ngày mai phải xác minh an toàn, không in giá trị ra output; không suy diễn rằng mục secrets rotation đã nghiệm thu.

## File local đã sửa/thêm, chưa commit/push

### Front-end repository (`Canon1609/FE_QL_Kho_Tieu_Doan`)
- `.github/workflows/deploy-fe.yml`: workflow production build/publish GHCR, gắn SHA, build arg Client ID từ GitHub Actions variable, deploy bằng digest qua gate.
- `Dockerfile`: kiểm tra build arg Google Client ID không rỗng.

Lưu ý: `Front-end/.env` là cấu hình local có sẵn, không được commit; không đưa giá trị Client ID vào báo cáo hoặc commit nhầm `.env`.

### Back-end repository (`Canon1609/BE_QL_Kho_Tieu_Doan`)
- `.github/workflows/deploy-be.yml`: workflow production publish/deploy theo digest.
- `deploy/compose.prod.yaml`: truyền `GOOGLE_CLIENT_ID` và `DB_ALLOW_PUBLIC_KEY_RETRIEVAL` vào backend.
- Có các deployment files từ công việc trước đang modified/untracked; cần xem `git status` và diff trước khi chọn file commit. Một số file hiện có gồm `deploy/PRODUCTION_PREP.md`, `deploy/scripts/bootstrap-production-db.sh`, `deploy/scripts/d5-production-deploy-gate`, `deploy/scripts/d5-deploy-be`, `deploy/scripts/d5-deploy-fe`, `deploy/scripts/d5-staging-backup`, `deploy/scripts/d5-staging-deploy`, `deploy/scripts/init-production-db.sh`, `deploy/scripts/install-staging-sudoers.sh`, `deploy/scripts/rotate-production-secrets.sh`, cùng thay đổi `deploy/CI_CD_SECRETS.md` và `deploy/scripts/d5-staging-deploy-gate`.
- `deploy/DEPLOYMENT_PROGRESS.md` (tài liệu bàn giao này).

Không có code nào được push/merge trong phiên này. Trước commit cần rà file deployment cũ không còn phù hợp, bỏ file không cần, chạy `git diff --check`/CI, và đảm bảo không đưa `.env`, credential hay dữ liệu nhạy cảm vào Git.

## Việc còn lại ngày mai

1. **Bảo mật thiết yếu và xoay secrets**
   - Kiểm tra trạng thái hiện tại của MySQL accounts và backend config bằng phép so khớp boolean, không in secret.
   - Hoàn tất/đồng bộ DB app/root credential và JWT secret theo quy trình có recovery, tránh reset database; xác nhận backend health và xác nhận credential cũ bị vô hiệu hóa khi phù hợp.
   - Runtime-test JWT (hợp lệ/sai/hết hạn/revoked auth version), role matrix và cross-unit access với dữ liệu kiểm thử được phép; ghi rõ case không thực thi.
   - Xem xét lỗ hổng runtime nghiêm trọng có thể khai thác thực tế; chỉ sửa trong phạm vi cần thiết, chạy regression tương ứng.
   - Kiểm tra đường deploy giới hạn trên VPS trước khi gỡ sudo toàn quyền và quyền Docker của `d5deploy`; giữ nguyên root SSH.
2. **Backup và restore**
   - Thiết lập backup production hàng tháng, quyền file root-only, integrity/checksum và retention.
   - Thực hiện restore rehearsal trong DB/volume cô lập; xác minh dữ liệu và ghi kết quả. Không ghi đè production.
3. **CI/CD production**
   - Hoàn thiện workflow FE/BE: merge vào `main` build, publish GHCR, SHA tag + digest, SSH host verification, deploy lock, health-check, app-only rollback; không deploy/cập nhật MySQL service hoặc volume khi code-only deploy.
   - Trước BE migration: backup production bắt buộc, chạy migration có kiểm soát và health-check; nếu thất bại rollback app, không tự rollback dữ liệu/migration phá hủy.
   - Thiết lập GitHub values bên dưới, xác minh package GHCR/private pull access và thử gate bằng digest thật trước khi bật tự động.
4. **Deploy/rollback và bảo toàn dữ liệu**
   - Thử deploy component-only và rollback thực tế có kiểm soát; xác minh DB container/volume/data không đổi.
   - Chỉ sau khi constrained deployment path PASS, thu hồi quyền broad sudo/Docker khỏi `d5deploy`; không đụng root SSH.
5. **Nghiệm thu**
   - Regression production (health, auth, quyền, Google link/login theo tài khoản được phép, các luồng nghiệp vụ do người dùng kiểm thử), backup/restore, deploy/rollback và xác nhận staging còn nguyên.
   - Không ghi case PASS nếu chưa chạy; không lưu credential/token.

## GitHub setup cần thực hiện (không dùng GitHub CLI)

Thực hiện ở **cả hai repository**: `Canon1609/FE_QL_Kho_Tieu_Doàn` (tên repository Git thực tế `FE_QL_Kho_Tieu_Doan`) và `Canon1609/BE_QL_Kho_Tieu_Doan`.

Đi tới **Repository → Settings → Secrets and variables → Actions**:

### Actions Variables
- `PRODUCTION_DEPLOY_ENABLED`: để `false` hoặc chưa bật cho tới khi deploy gate/rollback bằng digest thật đã PASS; sau đó đặt `true` để tự deploy khi push/merge vào `main`.
- `PRODUCTION_VPS_KNOWN_HOSTS`: SSH host-key line của VPS đã xác minh qua kênh tin cậy (không tin mù kết quả `ssh-keyscan` trong workflow).
- Riêng FE: `VITE_GOOGLE_CLIENT_ID`: Google OAuth Client ID hiện có, lấy từ cấu hình local, không tạo ID mới.

### Actions Secrets
- `PRODUCTION_VPS_HOST`: host/IP production.
- `PRODUCTION_VPS_USER`: deploy account giới hạn; không dùng root.
- `PRODUCTION_VPS_SSH_KEY`: private SSH key production riêng, cài public key vào account deploy giới hạn.

Không đặt secret/value vào chat, issue, commit hoặc workflow log. `GITHUB_TOKEN` là token tự cấp bởi Actions, không cần tạo PAT: workflow cần `packages: write`, và package GHCR phải cho phép repository tương ứng publish. VPS cần pull credential read-only cho GHCR nếu package private; cấu hình an toàn trên host, không log giá trị.

### Thao tác GitHub
1. Hoàn thiện và review file local trong hai repository; chỉ người dùng push/merge sau khi review.
2. Kiểm tra Actions permission của repository cho phép workflow `GITHUB_TOKEN` ghi packages.
3. Xác nhận GHCR packages `fe_ql_kho_tieu_doan` và `be_ql_kho_tieu_doan` liên kết/cho phép đúng repositories.
4. Thêm variables/secrets nêu trên ở cả hai repository (FE Client ID chỉ ở FE variable).
5. Để `PRODUCTION_DEPLOY_ENABLED` chưa bật cho đến khi test deploy/rollback và restricted account thành công; sau đó bật ở cả hai repository.
6. Merge code vào `main`; theo dõi Actions: build/publish digest, deploy gate, health-check và kết quả. Không dùng GitHub CLI.

## Giới hạn đã biết

- HTTP 200 cho trang SPA không chứng minh browser console/GIS; Google functionality được người dùng xác nhận hoạt động.
- 24/24 security suite hiện tại chủ yếu là guard/rate-limit/static checks; không được mô tả là runtime JWT/RBAC/cross-unit PASS.
- GHCR publish/pull, production Actions deploy, rollback thật, production monthly backup/restore rehearsal và thu hồi quyền `d5deploy` chưa được xác nhận PASS.
