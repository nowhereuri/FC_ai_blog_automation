# AWS EC2 배포 가이드

FC AI Blog Automation을 AWS EC2에 배포하는 방법입니다.

## 목차
1. [EC2 인스턴스 생성](#1-ec2-인스턴스-생성)
2. [초기 설정](#2-초기-설정)
3. [서비스 관리](#3-서비스-관리)
4. [비용 절약](#4-비용-절약)
5. [문제 해결](#5-문제-해결)

---

## 1. EC2 인스턴스 생성

### AWS Console에서 생성

1. **AWS Console 접속** → EC2 → 인스턴스 시작

2. **설정값:**

| 항목 | 권장값 |
|------|--------|
| AMI | Ubuntu Server 22.04 LTS (64-bit x86) |
| 인스턴스 유형 | t3.medium (2 vCPU, 4GB) 또는 t3.large |
| 키 페어 | 새로 생성 또는 기존 키 선택 |
| 스토리지 | 30GB gp3 |

3. **네트워크 설정 (보안 그룹):**

| 유형 | 포트 | 소스 | 용도 |
|------|------|------|------|
| SSH | 22 | 내 IP | SSH 접속 |
| Custom TCP | 8501 | 0.0.0.0/0 | Streamlit 대시보드 |

4. **인스턴스 시작** 클릭

---

## 2. 초기 설정

### SSH 접속

```bash
# 키 파일 권한 설정 (최초 1회)
chmod 400 your-key.pem

# SSH 접속
ssh -i your-key.pem ubuntu@<EC2-Public-IP>
```

### 자동 설정 스크립트 실행

```bash
# 프로젝트 클론
git clone https://github.com/nowhereuri/FC_ai_blog_automation.git
cd FC_ai_blog_automation

# 설정 스크립트 실행
chmod +x aws/setup_ec2.sh
./aws/setup_ec2.sh
```

### 환경 변수 설정

```bash
nano .env
```

필수 입력 항목:
```env
# LLM API (둘 중 하나 필수)
OPENAI_API_KEY=sk-...
GOOGLE_API_KEY=AIza...

# 네이버 계정 (필수)
NAVER_ID=your_id
NAVER_PASSWORD=your_password
NAVER_BLOG_URL=https://blog.naver.com/your_id

# Slack 알림 (선택)
SLACK_BOT_TOKEN=xoxb-...
SLACK_CHANNEL_ID=C...
```

### Docker 그룹 적용

```bash
# SSH 재접속 필요
exit
ssh -i your-key.pem ubuntu@<EC2-Public-IP>
```

---

## 3. 서비스 관리

### 방법 1: systemd 서비스 (권장)

```bash
# 서비스 시작
sudo systemctl start blog-automation

# 부팅 시 자동 시작 설정
sudo systemctl enable blog-automation

# 상태 확인
sudo systemctl status blog-automation

# 중지
sudo systemctl stop blog-automation

# 재시작
sudo systemctl restart blog-automation

# 로그 확인
sudo journalctl -u blog-automation -f
```

### 방법 2: Docker Compose 직접 실행

```bash
cd ~/FC_ai_blog_automation

# 시작 (백그라운드)
docker-compose up -d

# 로그 확인
docker-compose logs -f

# 중지
docker-compose down
```

### 대시보드 접속

```
http://<EC2-Public-IP>:8501
```

---

## 4. 비용 절약

### 예상 비용 (서울 리전, 24/7 운영)

| 항목 | 비용 |
|------|------|
| t3.medium (24/7) | ~$30/월 |
| t3.large (24/7) | ~$60/월 |
| 스토리지 30GB | ~$3/월 |
| 데이터 전송 | ~$1-5/월 |
| **총 (t3.medium)** | **~$35-40/월** |

### 비용 절약 방법

#### 방법 1: 필요할 때만 실행 (로컬에서 제어)

로컬 PC에서 AWS CLI로 EC2를 시작/중지:

```bash
# 1. AWS CLI 설치
# Windows: https://aws.amazon.com/cli/
# Mac: brew install awscli

# 2. AWS 자격 증명 설정
aws configure
# Access Key ID, Secret Key, Region 입력

# 3. 스크립트에 인스턴스 ID 설정
nano aws/ec2_start.sh
nano aws/ec2_stop.sh
# INSTANCE_ID="i-xxxxxxxxx" 부분 수정

# 4. 시작/중지
./aws/ec2_start.sh  # 시작
./aws/ec2_stop.sh   # 중지
```

**비용 효과:**
- 하루 2시간 사용 시: ~$3-5/월 (약 90% 절약)

#### 방법 2: 예약 인스턴스

- 1년 예약: ~30% 할인
- 3년 예약: ~50% 할인
- AWS Console → EC2 → 예약 인스턴스

#### 방법 3: 스팟 인스턴스

- 최대 90% 할인
- 단, 언제든 중단될 수 있음
- 테스트/개발 용도로 적합

---

## 5. 문제 해결

### Docker 권한 오류

```bash
# "permission denied" 오류 시
sudo usermod -aG docker $USER
exit
# SSH 재접속
```

### 포트 접속 불가

```bash
# 보안 그룹 확인
# AWS Console → EC2 → 보안 그룹 → 인바운드 규칙

# 8501 포트가 열려 있는지 확인
# 소스: 0.0.0.0/0
```

### 메모리 부족

```bash
# 메모리 확인
free -h

# Swap 추가 (메모리 부족 시)
sudo fallocate -l 4G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
```

### 디스크 공간 부족

```bash
# 디스크 확인
df -h

# Docker 정리
docker system prune -a

# 로그 정리
sudo journalctl --vacuum-time=7d
```

### 서비스 시작 실패

```bash
# 로그 확인
sudo journalctl -u blog-automation -n 100

# Docker 상태 확인
docker-compose ps
docker-compose logs
```

---

## 유용한 명령어

```bash
# 시스템 리소스 모니터링
htop

# Docker 컨테이너 상태
docker ps -a

# 실시간 로그
docker-compose logs -f

# 컨테이너 재시작
docker-compose restart

# 이미지 재빌드
docker-compose build --no-cache
docker-compose up -d
```

---

## 보안 권장사항

1. **SSH 키 관리**: .pem 파일을 안전하게 보관
2. **보안 그룹**: SSH는 "내 IP"로 제한
3. **.env 파일**: Git에 커밋하지 않음 (.gitignore에 포함)
4. **정기 업데이트**: `sudo apt update && sudo apt upgrade -y`
