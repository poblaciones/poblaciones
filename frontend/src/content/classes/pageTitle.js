// Título del navegador para las páginas cuyo nombre se conoce al cargar su contenido.
export default {
	activated() {
		this.applyTitle();
	},
	methods: {
		applyTitle() {
			if (this.title) {
				document.title = this.title + ' - Poblaciones';
			}
		}
	},
	watch: {
		title() {
			this.applyTitle();
		}
	}
};
