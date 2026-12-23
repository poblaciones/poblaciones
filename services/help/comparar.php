<?php

/**
 * Lo editado en la ayuda del sitio que todavía no está en estas fuentes. Lee de la entrada la respuesta de
 * `/ayuda?changes`. Sale con 0 si no falta nada, con 2 si falta y con 1 si la respuesta no es válida.
 */

use helena\classes\help\HelpPublication;

if (PHP_SAPI != 'cli')
	exit();

require_once dirname(__DIR__) . '/src/classes/help/HelpPublication.php';

$response = json_decode((string)stream_get_contents(STDIN), true);
if (isset($response['changed'], $response['removed']) == false)
{
	echo "El sitio no respondió con la lista de cambios de la ayuda.\n";
	exit(1);
}

$pending = [];
foreach ($response['changed'] as $path => $hash)
{
	$file = __DIR__ . '/' . $path;
	if (file_exists($file) == false)
		$pending[] = 'nuevo en el sitio:    help/' . $path;
	else if (HelpPublication::Hash($file) != $hash)
		$pending[] = 'distinto en el sitio: help/' . $path;
}
foreach ($response['removed'] as $path)
{
	if (file_exists(__DIR__ . '/' . $path))
		$pending[] = 'borrado en el sitio:  help/' . $path;
}

if (count($pending) == 0)
	exit(0);

echo "Hay ediciones del sitio que difieren de sus fuentes:\n";
foreach ($pending as $line)
{
	echo '  ' . $line . "\n";
}
exit(2);
