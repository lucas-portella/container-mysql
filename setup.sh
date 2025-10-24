#!/usr/bin/env bash

# Script que cria e configura container MySql para ambientes unix

GREEN="\e[32m"
YELLOW="\e[33m"
RED="\e[31m"
RESET="\e[0m"
MYSQL_IMAGE="mysql:latest"

if ! command -v docker &>/dev/null; then
  printf "${RED}Docker não está instalado!\n"
  printf "Instale antes de proceguir:\n"
  printf "https://www.docker.com/${RESET}\n"
  exit 1
fi

if docker info &>/dev/null; then
  printf "${GREEN}Servico do Docker esta disponivel.${RESET}\n"
else
  printf "${YELLOW}Servico do docker nao esta disponivel. Inicializando o servico.${RESET}\n"
  if command -v systemctl &>/dev/null; then
    sudo systemctl start docker
  elif command -v service &>/dev/null; then
    sudo service docker start
  elif command -v rc-service &>/dev/null; then
    sudo rc-service docker start
  fi
fi

if docker info &>/dev/null; then
  printf "${GREEN}Servico do Docker esta disponivel.${RESET}\n"
else
  printf "${RED}Não foi possível inicializar Docker. Inicialize manualmente.${RESET}\n"
  exit 2
fi

if docker image inspect $MYSQL_IMAGE &>/dev/null; then
  printf "${GREEN}A imagem do MySql ja está instalada.${RESET}\n"
else
  printf "${YELLOW}A imagem do MySql nao foi encontrada. Instalando.${RESET}\n"
  if docker pull $MYSQL_IMAGE &>/dev/null; then
    printf "${GREEN}A imagem do MySql foi instalda com sucesso.${RESET}\n"
  else
    printf "${RED}Não foi possível instalar a imagem do MySql. Abortando.${RESET}\n"
    exit 3
  fi
fi

while true; do
  read -s -p "Digite a senha de root do MySQL: " MYSQL_ROOT_PASSWORD
  echo ""
  read -s -p "Confirme a senha: " MYSQL_ROOT_PASSWORD_CONFIRM
  echo ""

  if [ "$MYSQL_ROOT_PASSWORD" == "$MYSQL_ROOT_PASSWORD_CONFIRM" ]; then
    break
  else
    printf "${RED}Senhas não coincidem.${RESET}\n"
  fi
done

read -p "Digite a porta do host destinada para o servico: " HOST_PORT
read -p "Digite a porta do container destinada para o servico: " CONTAINER_PORT

if [[ -z $HOST_PORT ]]; then
  printf "${YELLOW}Porta do servidor nao informada. Marcando como 3307.\n${RESET}"
  HOST_PORT=3307
fi
if [[ -z $CONTAINER_PORT ]]; then
  printf "${YELLOW}Porta do container nao informada. Marcando como 3306.\n${RESET}"
  CONTAINER_PORT=3306
fi

printf "${YELLOW}Criando arquivo compose.yaml\n${RESET}"
cat >compose.yaml <<EOF
services:
  db:
    image: ${MYSQL_IMAGE}
    container_name: mysql_server
    environment:
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
    ports:
      - "${HOST_PORT}:${CONTAINER_PORT}"
    volumes:
      - "mysql_data:/var/lib/mysql"

volumes:
  mysql_data:
EOF

if [[ -f compose.yaml ]]; then
  printf "${YELLOW}Constuindo o container..${RESET}\n"
  docker compose up -d
  printf "${GREEN}Instalacao concluida!\n"
  printf "Teste a instalacao com o comando:\n"
  printf "docker exec -it mysql_server mysql -uroot -p\n${RESET}"
fi
