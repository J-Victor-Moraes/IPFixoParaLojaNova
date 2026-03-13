#!/bin/bash

# --- Apresentação ---
clear
echo "======================================================"
echo "   SISTEMA DE CONFIGURAÇÃO DE IP ESTÁTICO - PDV v1.0"
echo "======================================================"
echo "Este script irá configurar o IPv4, Gateway e DNS."
echo ""

# --- Questionário Inicial ---
read -p "Deseja fixar o IP? (s/n): " RESPOSTA

if [[ "$RESPOSTA" != "s" && "$RESPOSTA" != "S" ]]; then
    echo "Operação cancelada pelo usuário. Encerrando..."
    exit 0
fi

# --- Identificação do PDV ---
echo ""
echo "Digite o número do PDV (1 a 53) ou 'n' para sair:"
read -p "Número: " PDV

# Opção de saída
if [[ "$PDV" == "n" || "$PDV" == "N" ]]; then
    echo "Saindo..."
    exit 0
fi

# Validação do intervalo (1 a 53)
if ! [[ "$PDV" =~ ^[0-9]+$ ]] || [ "$PDV" -lt 1 ] || [ "$PDV" -gt 53 ]; then
    echo "Erro: O número do PDV deve ser entre 1 e 53."
    exit 1
fi

# --- Lógica de Rede ---
INTERFACE=$(nmcli -t -f DEVICE,STATE device | grep ":connected" | cut -d: -f1 | head -n1)
GATEWAY=$(ip route | grep default | awk '{print $3}')
MASK_CIDR=$(ip -o -f inet addr show "$INTERFACE" | awk '{print $4}' | cut -d/ -f2)
NETWORK_PREFIX=$(echo "$GATEWAY" | cut -d. -f1-3)

# Cálculo do IP Alvo (200 + número do PDV)
ULTIMO_OCTETO=$((200 + PDV))
IP_ALVO="$NETWORK_PREFIX.$ULTIMO_OCTETO"

echo ""
echo "Verificando se o IP $IP_ALVO está disponível na rede..."

# --- Verificação de IP em Uso ---
# Tenta pingar o IP alvo. Se responder, o IP já está em uso.
if ping -c 1 -W 1 "$IP_ALVO" > /dev/null 2>&1; then
    echo "------------------------------------------------------"
    echo "ERRO CRÍTICO: O IP $IP_ALVO já está sendo usado!"
    echo "O script foi cancelado para evitar conflito de rede."
    echo "Por favor, configure o IP manualmente."
    echo "------------------------------------------------------"
    exit 1
fi

# --- Aplicação das Configurações ---
echo "Configurando IP $IP_ALVO no $INTERFACE..."

CON_NAME=$(nmcli -t -f NAME,DEVICE connection show --active | grep "$INTERFACE" | cut -d: -f1)

# Comando para fixar os dados
nmcli connection modify "$CON_NAME" \
    ipv4.addresses "$IP_ALVO/$MASK_CIDR" \
    ipv4.gateway "$GATEWAY" \
    ipv4.dns "1.1.1.1,1.0.0.1" \
    ipv4.method manual

# Reinicia a conexão para aplicar as mudanças
nmcli connection up "$CON_NAME" > /dev/null 2>&1

# --- Resumo Final ---
echo ""
echo "======================================================"
echo "        CONFIGURAÇÃO CONCLUÍDA COM SUCESSO!"
echo "======================================================"
echo "Interface: $INTERFACE"
echo "IP Setado: $IP_ALVO"
echo "Gateway:   $GATEWAY"
echo "Máscara:   /$MASK_CIDR"
echo "DNS:       1.1.1.1, 1.0.0.1"
echo "------------------------------------------------------"
echo "OBSERVAÇÃO: Se este PDV estava desligado antes e"
echo "outro dispositivo assumiu este IP, verifique fisicamente."
echo "======================================================"
