<template>
	<section v-if="sources.length > 0" class="ct-sources">
		<h2>Fuentes</h2>
		<ul>
			<li v-for="source in sources" :key="source.Id">
				<router-link :to="'/cartografia/' + source.Id">{{ source.Caption }}</router-link>.
				<a :href="address(source.Url)" target="_blank" rel="noopener">{{ address(source.Url) }}</a>
			</li>
		</ul>
	</section>
</template>

<script>
import { absoluteServerUrl } from '../classes/paths';

export default {
	name: 'SourceList',
	props: {
		sources: { type: Array, required: true }
	},
	methods: {
		address(url) {
			return absoluteServerUrl(url);
		}
	}
};
</script>
