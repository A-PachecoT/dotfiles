#!/bin/bash
# Hook job-started de los runners de hq (ACTIONS_RUNNER_HOOK_JOB_STARTED): guarda de disco.
# 30-dic: el disco libre de / bajaba de 12 GB a < 2 GB durante el CI (staging de Tracta frenado
# 10 min a 1,4 GB; ENOSPC en `.next`). Medido con un muestreo cada 20 s: un Frontend E2E deja
# 4,1 GB en _work (node_modules 1,5 + .next 1,5), Frontend Tests 1,6, el code-quality de tracta en
# hq-org-1 2,0, y cada Docker Build 3,5-4,6 GB de caché de build. Los jobs arrancan juntos y el
# disco no tiene cola: esta guarda espera a que haya DISCO_MIN_MB libres antes de arrancar.
# No falla nunca el job: pasado DISCO_ESPERA_MAX_S sigue igual y lo avisa en el log.
min="${DISCO_MIN_MB:-2500}"
max="${DISCO_ESPERA_MAX_S:-300}"
libre() { df -BM --output=avail / | tail -1 | tr -dc '0-9'; }
t=0
l=$(libre)
[ "$l" -ge "$min" ] && exit 0
echo "guarda de disco: ${l} MB libres < ${min} MB; espero hasta ${max} s a que otro job termine"
while [ "$t" -lt "$max" ]; do
  sleep 15; t=$((t + 15)); l=$(libre)
  if [ "$l" -ge "$min" ]; then echo "guarda de disco: ${l} MB libres tras ${t} s, arranco"; exit 0; fi
done
echo "::warning::guarda de disco: sólo ${l} MB libres en $(hostname) tras ${max} s; arranco igual"
exit 0
