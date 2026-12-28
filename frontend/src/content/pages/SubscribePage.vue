<template>
	<div class="ct-wrap ct-section ct-article">
		<h1>Suscribirse</h1>
		<div class="ct-body">
			<p>En la lista de distribución informamos sobre novedades, seminarios web y actualizaciones de la herramienta.</p>
			<p>La comunidad también puede dejar allí comentarios y dudas sobre el uso de la plataforma, y acercar proyectos o
				actividades relacionados con datos espaciales abiertos.</p>
		</div>
		<p class="ct-actions">
			<a class="ct-button" :href="listAddress" target="_blank" rel="noopener">Suscribirse a la lista</a>
		</p>
	</div>
</template>

<script>
export default {
	name: 'SubscribePage',
	data() {
		return { listAddress: 'http://poblaciones.org/mailman/listinfo/lista-poblaciones_poblaciones.org' };
	}
};
</script>
