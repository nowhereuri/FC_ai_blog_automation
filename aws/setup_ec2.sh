#!/bin/bash
# ============================================================
# FC AI Blog Automation - EC2 초기 설정 스크립트
# Ubuntu 22.04 LTS용
# ============================================================
# 사용법:
#   chmod +x setup_ec2.sh
#   ./setup_ec2.sh
# ============================================================

set -e  # 오류 발생 시 중단

echo "============================================================"
echo "  FC AI Blog Automation - EC2 Setup"
echo "============================================================"

# 색상 정의
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 로그 함수
log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# ============================================================
# 1. 시스템 업데이트
# ============================================================
log_info "시스템 패키지 업데이트 중..."
sudo apt update && sudo apt upgrade -y

# ============================================================
# 2. 필수 패키지 설치
# ============================================================
log_info "필수 패키지 설치 중..."
sudo apt install -y \
    apt-transport-https \
    ca-certificates \
    curl \
    gnupg \
    lsb-release \
    git \
    htop \
    nano

# ============================================================
# 3. Docker 설치
# ============================================================
if command -v docker &> /dev/null; then
    log_info "Docker가 이미 설치되어 있습니다."
else
    log_info "Docker 설치 중..."
    curl -fsSL https://get.docker.com | sh
    sudo usermod -aG docker $USER
    log_info "Docker 설치 완료"
fi

# ============================================================
# 4. Docker Compose 설치
# ============================================================
if command -v docker-compose &> /dev/null; then
    log_info "Docker Compose가 이미 설치되어 있습니다."
else
    log_info "Docker Compose 설치 중..."
    sudo apt install -y docker-compose
    log_info "Docker Compose 설치 완료"
fi

# ============================================================
# 5. 프로젝트 디렉토리 설정
# ============================================================
PROJECT_DIR="/home/$USER/FC_ai_blog_automation"

if [ -d "$PROJECT_DIR" ]; then
    log_info "프로젝트 디렉토리가 이미 존재합니다. 업데이트 중..."
    cd "$PROJECT_DIR"
    git pull origin main || git pull origin psy || true
else
    log_info "프로젝트 클론 중..."
    git clone https://github.com/nowhereuri/FC_ai_blog_automation.git "$PROJECT_DIR"
    cd "$PROJECT_DIR"
fi

# ============================================================
# 6. 환경 변수 파일 설정
# ============================================================
if [ ! -f "$PROJECT_DIR/.env" ]; then
    log_info ".env 파일 생성 중..."
    cp "$PROJECT_DIR/.env.example" "$PROJECT_DIR/.env"
    log_warn ".env 파일을 편집하여 API 키와 계정 정보를 입력하세요:"
    log_warn "  nano $PROJECT_DIR/.env"
else
    log_info ".env 파일이 이미 존재합니다."
fi

# ============================================================
# 7. 데이터 디렉토리 생성
# ============================================================
log_info "데이터 디렉토리 생성 중..."
mkdir -p "$PROJECT_DIR/data/chroma_db"
mkdir -p "$PROJECT_DIR/data/scraped_news"
mkdir -p "$PROJECT_DIR/data/generated_blogs"
mkdir -p "$PROJECT_DIR/data/images"
mkdir -p "$PROJECT_DIR/data/metadata"
mkdir -p "$PROJECT_DIR/data/temp"
mkdir -p "$PROJECT_DIR/logs"
mkdir -p "$PROJECT_DIR/chrome_profile"

# ============================================================
# 8. systemd 서비스 설치
# ============================================================
log_info "systemd 서비스 설치 중..."
sudo cp "$PROJECT_DIR/aws/blog-automation.service" /etc/systemd/system/ 2>/dev/null || true
sudo systemctl daemon-reload

# ============================================================
# 9. 방화벽 설정 (UFW)
# ============================================================
log_info "방화벽 설정 중..."
sudo ufw allow 22/tcp    # SSH
sudo ufw allow 8501/tcp  # Streamlit
sudo ufw --force enable

# ============================================================
# 10. Docker 빌드
# ============================================================
log_info "Docker 이미지 빌드 중... (시간이 걸릴 수 있습니다)"
cd "$PROJECT_DIR"
sudo docker-compose build

# ============================================================
# 완료
# ============================================================
echo ""
echo "============================================================"
echo -e "${GREEN}  설치 완료!${NC}"
echo "============================================================"
echo ""
echo "다음 단계:"
echo "  1. .env 파일 편집:"
echo "     nano $PROJECT_DIR/.env"
echo ""
echo "  2. 서비스 시작:"
echo "     sudo systemctl start blog-automation"
echo "     sudo systemctl enable blog-automation  # 부팅 시 자동 시작"
echo ""
echo "  3. 또는 수동 실행:"
echo "     cd $PROJECT_DIR"
echo "     docker-compose up -d"
echo ""
echo "  4. 대시보드 접속:"
echo "     http://<EC2-Public-IP>:8501"
echo ""
echo "  5. 로그 확인:"
echo "     docker-compose logs -f"
echo ""
log_warn "Docker 그룹 적용을 위해 재로그인이 필요합니다:"
log_warn "  exit 후 다시 SSH 접속"
echo "============================================================"
