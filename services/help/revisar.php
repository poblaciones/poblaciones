<?php

/** Uso, desde services/: php help/revisar.php [--archivos ruta1 ... | lista.txt] Las rutas son relativas a la raíz del repositorio. Sale con 1 si hay problemas. */

use helena\classes\help\HelpDestinations;
use helena\classes\help\HelpLibrary;
use helena\classes\help\HelpLint;

if (PHP_SAPI != 'cli')
	exit();

spl_autoload_register(function(string $class) : void {
	$prefixes = ['minga\\framework\\' => '/src/framework/src/', 'helena\\' => '/src/'];
	foreach ($prefixes as $prefix => $folder)
	{
		if (strpos($class, $prefix) === 0)
		{
			$file = dirname(__DIR__) . $folder . str_replace('\\', '/', substr($class, strlen($prefix))) . '.php';
			if (file_exists($file))
			{
				require_once $file;
				return;
			}
		}
	}
});

$changed = [];
$arguments = array_slice($argv, 1);
if (count($arguments) > 0)
{
	if ($arguments[0] == '--archivos')
		$changed = array_slice($arguments, 1);
	else
		$changed = file($arguments[0], FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES);
}

$lint = new HelpLint(new HelpLibrary(__DIR__), new HelpDestinations(), dirname(__DIR__, 2));
$problems = $lint->Problems();
if (count($problems) == 0)
	echo "Ayuda: sin problemas.\n";
else
	echo 'Ayuda: ' . count($problems) . " problemas.\n- " . implode("\n- ", $problems) . "\n";

if (count($changed) > 0)
{
	$affected = $lint->Affected($changed);
	echo "\nArtículos a revisar por los " . count($changed) . ' archivos modificados: ' . count($affected) . ".\n";
	foreach ($affected as $article)
	{
		echo '- ' . $article['title'] . ' (' . $article['file'] . '): ' . implode(', ', $article['matches']) . "\n";
	}
	echo "Buscar además por las palabras clave y los rótulos de pantalla (help/pautas_ayuda.md).\n";
}

if (count($problems) > 0)
	exit(1);
