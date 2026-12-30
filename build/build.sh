#!/bin/bash
# fileencoding=utf8
# lineends=linux

# Sube relese a servidor de producción o beta
# parámetros:
#    vendor (opcional): sube directorio vendor
#    help (opcional): arma un release que solo contiene la ayuda; sin este parámetro la ayuda no se sube
#    [TAG] (opcional): un valor para agregar como tag de versión de git
#

vendor=false
solo_ayuda=false
#compile and test: cyt
cyt=false
output=./release

# En Git Bash, `php` puede pasar por winpty, que rechaza la entrada redirigida.
php_exe="php"
if command -v php.exe > /dev/null; then
    php_exe="php.exe"
fi

# manejo de parámetros
if [ "$2" == "" ]; then
	echo "*** Para marcar el tag en git, agregarlo como parámetro ***"
else
	echo "*** Marcando el tag v$2 ***"
	git tag v$2
fi

while test $# -gt 0
do
	case "$1" in
		vendor)
			vendor=true
			echo "*** Upload incluye Vendor ***"
			;;
		help)
			solo_ayuda=true
			echo "*** Upload solo de la ayuda ***"
			;;
	esac
	shift
done

if [ $cyt = true ]; then
	cd ../services
	echo "*** Test y compilación pre release... ***"
	echo "Compilando..."
	if [[ `./vendor/bin/phpstan analyse -c phpstan.neon -l 5 --memory-limit 1024M -q . || echo Err` ]]; then
		echo "Error en compilación, cancelando build."
		echo
		read -n1 -r -p "Press any key to continue..." key
		exit 1
	fi
	echo

	echo "Corriendo tests..."
	if [[ `./vendor/bin/phpunit --stop-on-failure 2> /dev/null || echo Err` ]]; then
		echo "Error en tests, cancelando build."
		echo
		read -n1 -r -p "Press any key to continue..." key
		exit 1
	fi
	echo

	cd -
fi

comprimir_release() {
	tar cjvf $output.tar.bz2 -C $output . >$output-5_tar.log
}

echo "*** Preparando en $output ***"

echo "*** Borra release anterior si había y/o crea el directorio"
rm -f $output.tar.bz2
rm -rf $output
mkdir -p $output

if [ $solo_ayuda = true ]; then
	echo "*** Verifica la ayuda"
	if ! "$php_exe" ../services/help/revisar.php; then
		echo "La ayuda tiene problemas, cancelando build."
		read -n1 -r -p "Press any key to continue..." key
		exit 1
	fi
	echo "*** Copia y comprime la ayuda"
	mkdir -p $output/help
	cp -vr ../services/help/entries $output/help/ >$output-1_copy.log || exit 1
	cp -vr ../services/help/images $output/help/ >>$output-1_copy.log || exit 1
	comprimir_release || exit 1
	echo "*** Release de ayuda generado con éxito"
	read -n1 -r -p "Press any key to continue..." key
	exit 0
fi

echo "*** Genera proxies de doctrine"
cd ../services
rm -rf ./doctrine_proxies
./vendor/doctrine/orm/bin/doctrine orm:generate-proxies>../build/$output-2_proxies.log
cd ../build

echo "*** 1. Copia todo lo que hay que subir"
echo >$output-1_copy.log
cp -vr ../services/startup.php $output>>$output-1_copy.log
cp -vr ../services/phpstan.neon $output>>$output-1_copy.log
cp -vr ../services/phpunit.xml $output>>$output-1_copy.log
cp -vr ../services/py $output>>$output-1_copy.log
cp -vr ../services/src $output>>$output-1_copy.log
cp -vr ../services/config $output>>$output-1_copy.log
cp -vr ../services/resources $output>>$output-1_copy.log
cp -vr ../services/web $output>>$output-1_copy.log
cp -vr ../services/templates $output>>$output-1_copy.log
cp -vr ../services/routes $output>>$output-1_copy.log
cp -vr ../services/doctrine_proxies $output>>$output-1_copy.log

if [ $vendor = true ]; then
	cp -vr ../services/vendor $output>>$output-1_copy.log
        rm -rf $output/vendor/phpstan
fi

rm -rf $output/src/framework/data

echo "*** 2. Borra lo que no se sube"
find $output/config ! -name 'settings.php.sample' -type f -exec rm -f {} +
rm -f $output/web/.htaccess
rm -f $output/web/IIRF.ini
rm -f $output/web/web.config

echo "*** 3. Compila el reproductor de videografías"
# Va antes del frontend, que copia static/ al release.
if ! { npm install --prefix ../frontend/videography && npm run construir --prefix ../frontend/videography; } >$output-3_videography.log; then
    echo " LA COMPILACION DEL REPRODUCTOR FALLO!!"
    read -n1 -r -p "Press any key to continue..." key
    exit 1
fi

rmcache=echo
echo "*** 3. Compila frontend RELEASE"
npm run upload --prefix ../frontend/>$output-3_build.log
if [[ ! -d $output/web/static ]]; then
    echo " LA COMPILACION FALLO!!"
    read -n1 -r -p "Press any key to continue..." key
    exit 1
fi

echo "*** 4. Copia archivos adicionales"
mkdir $output/web/static/css

cp ../services/web/static/js/jquery-1.10.1.min.js $output/web/static/js/jquery-1.10.1.min.js>$output-4_copy.log
cp ../services/web/static/js/js.js $output/web/static/js/js.js>$output-4_copy.log
cp ../services/web/static/css/styles.css $output/web/static/css/styles.css>>$output-4_copy.log
cp ../services/web/static/css/authenticate.css $output/web/static/css/authenticate.css>>$output-4_copy.log
cp -r ../frontend/static/img $output/web/static/>>$output-4_copy.log
# La compilación del frontend vacía web/static, por eso los archivos de la ayuda se copian después.
cp -r ../services/web/static/help $output/web/static/>>$output-4_copy.log
cp $output/templates/index.html.twig $output/templates/frontend/>>$output-4_copy.log
cp $output/templates/table.html.twig $output/templates/frontend/>>$output-4_copy.log
cp $output/templates/backoffice.html.twig $output/templates/frontend/>>$output-4_copy.log
cp $output/templates/credentials.html.twig $output/templates/frontend/>>$output-4_copy.log
cp $output/templates/content.html.twig $output/templates/frontend/>>$output-4_copy.log
cp $output/templates/studio.html.twig $output/templates/frontend/>>$output-4_copy.log
cp $output/templates/admins.html.twig $output/templates/frontend/>>$output-4_copy.log
cp $output/templates/packs.html.twig $output/templates/frontend/>>$output-4_copy.log

echo "*** 5. Borra maps"
rm -f $output/web/static/js/*.map

echo "*** 5. Crea release comprimido"
comprimir_release

echo "*** Release generado con éxito"

read -n1 -r -p "Press any key to continue..." key
