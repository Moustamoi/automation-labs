#!/usr/bin/env bash
set -euo pipefail #permet d'arreter un script de deploiement a la premiere erreur

REF="$1" # permet de donner une ref git a deployr
SHA=$(git rev-parse --verify "${REF}^{commit}") # cela permet de trasnfomer le ref en SHA 

scriptlab=$(mktemp -d) # cree un dossier scriptlab temporaire
git archive "$SHA" app | tar -x -C "$scriptlab" # extrait le code dans le dossier temporaire
cd "$scriptlab/app" # se place dans la copie 
npm ci # installation de la dependence demandé
npm run lint
npm run test
npm prune --omit=dev # permer d'ignorer tt les paquets de developpement 
tar -c . | ssh -i ~/.ssh/usine_lab deploy@srv-test 'tar -x -C /opt/reservations' # archive le dossier et l'extrait sur  le serv test
printf 'APP_VERSION=%s\nAPP_COMMIT=%s\n' "1.0.0" "$SHA" | ssh -i ~/.ssh/usine_lab deploy@srv-test 'sudo tee /etc/reservations/reservations.env > /dev/null' # écrit le fichier d'environnement
ssh -i ~/.ssh/usine_lab deploy@srv-test 'ls -ld /etc/reservations; cat /etc/reservations/reservations.env' #  affiche les droits du dossier et le contenu 
ssh -i ~/.ssh/usine_lab deploy@srv-test 'sudo service reservations restart' # redémarre le service dans le serv test
curl -fsS --retry 10 http://srv-test:8080/health # merci la solution :)
