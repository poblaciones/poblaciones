import str from '@/common/framework/str';
import h from '@/map/js/helper';

// Rótulo de una variable en el panel de resumen: su nombre (o «Conteo» si no tiene) y, aparte, la unidad de
// normalización cuando no es un porcentaje.
export default {
	Name(variable) {
		var ret = variable.Name;
		if (!ret) {
			ret = 'Conteo';
		}
		return str.RemoveDot(ret);
	},
	Divider(variable) {
		if (variable.IsGap) {
			return '';
		}
		var normalization = h.ResolveNormalizationCaption(variable);
		if (normalization === '%') {
			return '';
		}
		return normalization;
	},
};
