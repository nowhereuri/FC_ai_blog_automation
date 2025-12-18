#!/bin/bash
# ============================================================
# EC2 인스턴스 시작 스크립트 (로컬에서 실행)
# ============================================================
# 사전 요구사항:
#   1. AWS CLI 설치: https://aws.amazon.com/cli/
#   2. AWS 자격 증명 설정: aws configure
#   3. 인스턴스 ID 설정 (아래 INSTANCE_ID 수정)
#
# 사용법:
#   chmod +x ec2_start.sh
#   ./ec2_start.sh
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
    log_warn "AWS Console → EC2 → 인스턴스 → 인스턴스 ID 복사"
    exit 1
fi

# AWS CLI 확인
if ! command -v aws &> /dev/null; then
    log_error "AWS CLI가 설치되어 있지 않습니다."
    log_warn "설치: https://aws.amazon.com/cli/"
    exit 1
fi

# 현재 상태 확인
log_info "인스턴스 상태 확인 중..."
STATE=$(aws ec2 describe-instances \
    --instance-ids "$INSTANCE_ID" \
    --region "$REGION" \
    --query 'Reservations[0].Instances[0].State.Name' \
    --output text 2>/dev/null)

if [ "$STATE" = "running" ]; then
    log_info "인스턴스가 이미 실행 중입니다."

    # Public IP 가져오기
    PUBLIC_IP=$(aws ec2 describe-instances \
        --instance-ids "$INSTANCE_ID" \
        --region "$REGION" \
        --query 'Reservations[0].Instances[0].PublicIpAddress' \
        --output text)

    echo ""
    echo "============================================================"
    echo -e "대시보드 URL: ${GREEN}http://${PUBLIC_IP}:8501${NC}"
    echo -e "SSH 접속: ${GREEN}ssh -i your-key.pem ubuntu@${PUBLIC_IP}${NC}"
    echo "============================================================"
    exit 0
fi

# 인스턴스 시작
log_info "인스턴스 시작 중..."
aws ec2 start-instances \
    --instance-ids "$INSTANCE_ID" \
    --region "$REGION" > /dev/null

# 실행 대기
log_info "인스턴스 실행 대기 중... (약 30-60초)"
aws ec2 wait instance-running \
    --instance-ids "$INSTANCE_ID" \
    --region "$REGION"

# Public IP 가져오기
sleep 5  # IP 할당 대기
PUBLIC_IP=$(aws ec2 describe-instances \
    --instance-ids "$INSTANCE_ID" \
    --region "$REGION" \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text)

echo ""
echo "============================================================"
echo -e "${GREEN}인스턴스 시작 완료!${NC}"
echo "============================================================"
echo ""
echo -e "대시보드 URL: ${GREEN}http://${PUBLIC_IP}:8501${NC}"
echo -e "SSH 접속: ${GREEN}ssh -i your-key.pem ubuntu@${PUBLIC_IP}${NC}"
echo ""
log_warn "서비스 시작까지 1-2분 소요될 수 있습니다."
echo "============================================================"
