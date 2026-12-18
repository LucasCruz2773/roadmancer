#!/bin/zsh
# Roda o Godot (os prints automáticos, as bancadas) sem tirar quem está usando o Mac do que está fazendo.
# O Godot se traz para a frente sozinho quando abre (mesmo com `open -g`), então este script fica de olho:
# sempre que a janela do teste passa para a frente, devolve a frente para o último programa que a pessoa
# estava usando (sem pedir permissão nenhuma: é o mesmo que clicar no ícone dele no Dock). O jogo em modo de
# teste abre a janela pequena, no canto e sem foco. Espera o jogo fechar; a saída (prints e erros) vai para o log.
#   tools/rodar_sem_foco.sh <log> <argumentos do Godot...>
# Ex.: tools/rodar_sem_foco.sh /tmp/p.log --path "$PWD" --audio-driver Dummy res://scenes/partida.tscn -- --captura=/tmp/p
LOG="$1"
shift
GODOT_APP="${GODOT_APP:-/Applications/Godot_mono.app}"
: > "$LOG"

frente_pid() {
	lsappinfo info -only pid "$(lsappinfo front)" 2>/dev/null | sed -n 's/.*pid = \([0-9]*\).*/\1/p'
}
frente_caminho() {
	lsappinfo info -only bundlepath "$(lsappinfo front)" 2>/dev/null | sed -n 's/.*bundle path="\([^"]*\)".*/\1/p'
}

ANTES="$(frente_caminho)"
TEMPO="${TEMPO:-240}" # segundos: um erro de script pode deixar o jogo aberto esperando; passou disso, fecha
INICIO=$SECONDS
open -g -n -W --stdout "$LOG" --stderr "$LOG" -a "$GODOT_APP" --args "$@" &
ABRIU=$!
TESTE=""
while kill -0 $ABRIU 2>/dev/null; do
	if (( SECONDS - INICIO > TEMPO )) && [[ -n "$TESTE" ]]; then
		echo "rodar_sem_foco: passou de ${TEMPO}s, fechando o jogo" >> "$LOG"
		kill "$TESTE" 2>/dev/null
	fi
	if [[ -z "$TESTE" ]]; then
		TESTE="$(pgrep -n -f "MacOS/Godot .*--captura" 2>/dev/null)"
	fi
	P="$(frente_pid)"
	if [[ -n "$TESTE" && "$P" == "$TESTE" ]]; then
		[[ -n "$ANTES" ]] && open -a "$ANTES"
	elif [[ -n "$P" ]]; then
		C="$(frente_caminho)"
		[[ -n "$C" ]] && ANTES="$C"
	fi
	sleep 0.05
done
wait $ABRIU
