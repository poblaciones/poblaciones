// Mismo corte que common/styles/admin/narrow.css.
const NARROW_QUERY = '(max-width: 768px)';

/** Aporta «isNarrow», que se actualiza al girar el teléfono o cambiar el ancho de la ventana. */
export default {
	data() {
		return { isNarrow: false };
	},
	created() {
		this.narrowQuery = window.matchMedia(NARROW_QUERY);
		this.onNarrowChange = () => {
			this.isNarrow = this.narrowQuery.matches;
		};
		this.narrowQuery.addEventListener('change', this.onNarrowChange);
		this.onNarrowChange();
	},
	beforeDestroy() {
		this.narrowQuery.removeEventListener('change', this.onNarrowChange);
	}
};
