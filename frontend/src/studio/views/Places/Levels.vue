<template>
	<div>
		<invoker ref="invoker"></invoker>
		<level-popup ref="levelPopup" :levels="levels" :boundaries="boundaries" @completed="loadData"></level-popup>
		<exception-popup ref="exceptionPopup" :levels="levels" @completed="loadData"></exception-popup>

		<md-button @click="createLevel">
			<md-icon>add_circle_outline</md-icon>
			Nuevo nivel
		</md-button>
		<mp-grid :items="levels" :columns="levelColumns" :rowClick="onLevelClick" :pageSize="null" emptyMessage="No hay niveles." />
		<p>Los temas de las medidas se editan en <a :href="packsUrl" target="_blank">Categoría de indicador</a>.</p>

		<div class="md-subheading">Excepciones</div>
		<md-button @click="createException">
			<md-icon>add_circle_outline</md-icon>
			Nueva excepción
		</md-button>
		<mp-grid :items="exceptionRows" :columns="exceptionColumns" :rowClick="onExceptionClick" canDelete
						 entityName="excepción" emptyMessage="No hay excepciones." @itemDelete="onExceptionDelete" />
	</div>
</template>

<script>
import LevelPopup from './LevelPopup';
import ExceptionPopup from './ExceptionPopup';

export default {
	name: 'Levels',
	components: { LevelPopup, ExceptionPopup },
	data() {
		return { rawLevels: [], exceptions: [], boundaries: [] };
	},
	computed: {
		packsUrl() {
			return window.host + '/packs';
		},
		levels() {
			return this.rawLevels.map(function (level) {
				let state = 'Habilitado';
				if (!Number(level.IsEnabled)) {
					state = 'Deshabilitado';
				}
				return Object.assign({ State: state }, level);
			});
		},
		exceptionRows() {
			return this.exceptions.map((exception) => {
				const level = this.levels.find((item) => item.Id === exception.LevelId);
				let effect = 'Se llama «' + exception.Caption + '»';
				if (Number(exception.IsHidden)) {
					effect = 'Sin fichas';
				}
				return Object.assign({ LevelCaption: level.Caption, Effect: effect }, exception);
			});
		},
		levelColumns() {
			return [
				{ property: 'SortOrder', caption: 'Orden', sortable: false },
				{ property: 'Caption', caption: 'Nivel', sortable: false },
				{ property: 'BoundaryCaption', caption: 'Delimitación', sortable: false },
				{ property: 'Places', caption: 'Fichas', sortable: false },
				{ property: 'State', caption: 'Estado', sortable: false }
			];
		},
		exceptionColumns() {
			return [
				{ property: 'LevelCaption', caption: 'Nivel' },
				{ property: 'ItemCaption', caption: 'En' },
				{ property: 'Effect', caption: 'Efecto' }
			];
		}
	},
	mounted() {
		this.loadData();
	},
	methods: {
		loadData() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo niveles', window.Db, window.Db.GetPlaceLevels).then(function (result) {
				loc.rawLevels = result.Levels;
				loc.exceptions = result.Exceptions;
				loc.boundaries = result.Boundaries;
			});
		},
		createLevel() {
			this.$refs.levelPopup.show({
				Id: 0, BoundaryId: null, Caption: '', CaptionPlural: '', Slug: '', SortOrder: this.levels.length + 1,
				IsCountry: 0, IsGrouping: 0, IsEnabled: 1, ChildLevelIds: []
			});
		},
		createException() {
			this.$refs.exceptionPopup.show({ Id: 0, LevelId: null, ItemId: null, ItemCaption: '', Caption: '', CaptionPlural: '', IsHidden: 0 });
		},
		onLevelClick(grid, level) {
			this.$refs.levelPopup.show(level);
		},
		onExceptionClick(grid, exception) {
			this.$refs.exceptionPopup.show(exception);
		},
		onExceptionDelete(exception) {
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.DeletePlaceException, exception).then(function () {
				loc.loadData();
			});
		}
	}
};
</script>
