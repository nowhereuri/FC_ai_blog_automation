#!/bin/bash
# ============================================================
# EC2 인스턴스 중지 스크립트 (로컬에서 실행)
# ============================================================
# 비용 절약을 위해 사용하지 않을 때 인스턴스를 중지합니다.
# 중지 상태에서는 스토리지 비용만 발생합니다. (약 $3/월)
#
# 사용법:
#   chmod +x ec2_stop.sh
#   ./ec2_stop.sh
# ============================================================

# ========== 설정 (수정 필요) ==========
INSTANCE_ID="i-xxxxxxxxxxxxxxxxx"  # EC2 인스턴스 ID
REGION="ap-northeast-2"            # 리전 (서울: ap-northeast-2)
# =====================================

# 색상 정의
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# 인스턴스 ID 확인
if [ "$INSTANCE_ID" = "i-xxxxxxxxxxxxxxxxx" ]; then
    log_error "INSTANCE_ID를 설정해주세요."
    exit 1
fi

# AWS CLI 확인
if ! command -v aws &> /dev/null; then
    log_error "AWS CLI가 설치되어 있지 않습니다."
    exit 1
fi

# 현재 상태 확인
log_info "인스턴스 상태 확인 중..."
STATE=$(aws ec2 describe-instances \
    --instance-ids "$INSTANCE_ID" \
    --region "$REGION" \
    --query 'Reservations[0].Instances[0].State.Name' \
    --output text 2>/dev/null)

if [ "$STATE" = "stopped" ]; then
    log_info "인스턴스가 이미 중지 상태입니다."
    exit 0
fi

if [ "$STATE" != "running" ]; then
    log_warn "인스턴스 상태: $STATE"
    log_warn "running 상태가 아니면 중지할 수 없습니다."
    exit 1
fi

# 확인 프롬프트
echo ""
log_warn "인스턴스를 중지하면 대시보드에 접속할 수 없습니다."
read -p "정말 중지하시겠습니까? (y/N): " confirm

if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
    log_info "취소되었습니다."
    exit 0
fi

# 인스턴스 중지
log_info "인스턴스 중지 중..."
aws ec2 stop-instances \
    --instance-ids "$INSTANCE_ID" \
    --region "$REGION" > /dev/null

# 중지 대기
log_info "인스턴스 중지 대기 중..."
aws ec2 wait instance-stopped \
    --instance-ids "$INSTANCE_ID" \
    --region "$REGION"

echo ""
echo "============================================================"
echo -e "${GREEN}인스턴스 중지 완료!${NC}"
echo "============================================================"
echo ""
echo "비용 절약:"
echo "  - EC2 요금: 0원 (중지 상태)"
echo "  - 스토리지 요금: 약 \$0.10/일 (30GB 기준)"
echo ""
echo "다시 시작하려면: ./ec2_start.sh"
echo "============================================================"
