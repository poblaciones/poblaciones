<template>
	<div class="no-print summaryToolbar" v-if="hasConfiguration" style="flex-direction: row; align-self: flex-end;">

		<!-- En un teléfono, deshacer y rehacer no se ofrecen: restan lugar a las acciones principales. -->
		<button v-if="history.CanUndo && !$isMobile()" type="button" class="mp-btn mp-btn--float"
						@click="undo" :title="undoTitle" :aria-label="history.UndoLabel" aria-keyshortcuts="Control+Z">
			<i class="fas fa-undo-alt" />
		</button>
		<button v-if="history.CanRedo && !$isMobile()" type="button" class="mp-btn mp-btn--float"
						@click="redo" :title="redoTitle" :aria-label="history.RedoLabel" aria-keyshortcuts="Control+Y">
			<i class="fas fa-redo-alt" />
		</button>

		<mp-dropdown-menu :items="captureItems" @itemClick="captureSelected" :floatRight="false"
											icon="fas fa-camera" variant="float" tooltip="Guardar como" />

		<button v-for="mode in selectionModes" :key="mode.Name" type="button"
						@click="setMode(mode.Action)"
						class="mp-btn mp-btn--float" :class="getActive(mode.Action)"
						:title="mode.Name" :aria-label="mode.Name" :aria-pressed="$ariaPressed(isModeSelected(mode.Action))">
			<i :class="mode.Icon" />
		</button>

		<mp-dropdown-menu v-if="Use.UseAnnotations" :items="annotationItems" @itemClick="annotationSelected" :floatRight="false"
											:icon="annotationsIcon" variant="float" tooltip="Anotaciones" :selected="isListModeActive" />

		<mp-dropdown-menu v-if="Use.UseAnnotations && reception.ButtonVisible()" :items="receptionItems" @itemClick="receptionSelected" :floatRight="false"
											icon="fas fa-bullhorn" variant="float" tooltip="Comentar" :selected="isReceptionModeActive" />

		<button v-if="Use.UsePivot && hasTableMetrics" type="button" @click="openTable"
						class="mp-btn mp-btn--float"
						title="Ver como tabla" aria-label="Ver como tabla">
			<i class="fas fa-table" />
		</button>

		<mp-dropdown-menu :items="shareItems" @itemClick="shareSelected" :floatRight="false" v-if="!hasNativeShare()"
											icon="fas fa-share-alt" variant="float" tooltip="Compartir" @dropDownOpened="dropDownOpened" />

		<button type="button" v-else
						@click="nativeShare"
						class="mp-btn mp-btn--float"
						title="Compartir" aria-label="Compartir">
			<i class="fas fa-share-alt" />
		</button>

		<mp-dropdown-menu v-if="!$isMobile()" :items="getHelpItems()" @itemClick="helpSelected" :floatRight="false"
											icon="fas fa-question" variant="float" tooltip="Ayuda" />

		<button v-if='Use.UseFavorites && user.Logged' type="button" class="mp-btn mp-btn--float" title="Agregar a favoritos" aria-label="Agregar a favoritos" @click="setFavorite()">
			<i class="far fa-heart" />
		</button>

		<mp-dropdown-menu v-if='!user.Logged' :items="getLoginItems()" @itemClick="loginSelected" :floatRight="false"
											icon="fas fa-sign-in-alt" variant="float" tooltip="Ingresar/Registrarse" />
		<mp-dropdown-menu v-else :items="userItems" @itemClick="userSelected" :floatRight="false"
											variant="float" :tooltip="userTooltip">
			<template slot="trigger">
				<i v-if="!userPicture" class="fas fa-user" />
				<img v-else :src="userPicture" :alt="userTooltip" class="avatar" />
			</template>
		</mp-dropdown-menu>
		<div style="clear: both"></div>
	</div>
</template>

<script>
	import arr from '@/common/framework/arr';
	import err from '@/common/framework/err';

	import MapExport from '@/map/classes/MapExport';
	import ReceptionPolicy from '@/map/classes/ReceptionPolicy';
	import AnnotationTypes from '@/map/classes/AnnotationTypes';
	import TableLink from '@/map/classes/TableLink';
	import authentication from '@/common/js/authentication';

	// Herramientas de dibujo del menú «Anotaciones», en el orden de los menús de AnnotationTypes.
	const ANNOTATION_MODES = AnnotationTypes.MENU_ORDER;

	// Destino de lo que se dibuja: una lista propia o el buzón de la cartografía.
	const DESTINATION_LIST = 'LIST';
	const DESTINATION_RECEPTION = 'RECEPTION';
	const RECEIVED_KEY = 'RECEIVED';
	const PANEL_KEY = 'ANNOTATIONS';

	export default {
		name: 'toolbar',
		data() {
			return {
				currentGradientOpacity: 0.35
			};
		},
		props: [
			'frame',
			'user',
			'config',
			'work',
			'toolbarStates',
			'metrics'
		],
		components: {
		},
		mounted() {
		},
		methods: {
			undo() {
				window.SegMap.History.Undo();
			},
			redo() {
				window.SegMap.History.Redo();
			},
			switchMapProvider() {
				window.SegMap.SwitchSessionProvider().then(function () {
					location.reload();
				});
			},
			isEmptyObject(obj) {
				if (!obj || obj.constructor !== Object) return false;
				return Object.keys(obj).filter(key => key !== '__ob__').length === 0;
			},
			// Muestra como tabla los indicadores activos, con la selección del mapa.
			openTable() {
				window.Popups.TableView.show(this.metrics);
			},
			showTutorial() {
				window.Popups.Tour.show();
			},
			showEmbeddedMapPopUp() {
				window.Popups.Embedding.show();
			},
			captureMapImage(format) {
				var mapExport = new MapExport(this.work.Current);
				mapExport.ExportImage(format);
			},
			captureMapPdf(landscape) {
				var mapExport = new MapExport(this.work.Current);
				mapExport.ExportPdf(landscape);
			},
			nativeShare() {
				navigator.share({
					title: document.title,
					//text: 'Mira este contenido interesante',
					url: document.location.href
				});
			},
			hasNativeShare() {
				return (navigator.share !== undefined);
			},
			captureSelected(item) {
				switch (item.key) {
					case 'JPG':
						this.captureMapImage('jpeg');
						break;
					case 'PNG':
						this.captureMapImage('png');
						break;
					case 'PDF':
						this.captureMapPdf(false);
						break;
					case 'PDFA':
						this.captureMapPdf(true);
						break;
					default:
				}
			},
			getUrl(app) {
				var title = document.title;
				var url = document.location.href + '&linkname=' + title + 'linknote=';
				var ret = 'https://www.addtoany.com/add_to/' + app + '?linkurl=' + encodeURIComponent(url);
				return ret;
			},
			shareSelected(item) {
				switch (item.key) {
					case 'EMBED':
						this.showEmbeddedMapPopUp();
						break;
					case 'FACEBOOK':
						window.open(this.getUrl('facebook'), '', "width=620,height=620,resizable=yes,scrollbars=yes");
						break;
					case 'LINKEDIN':
						window.open(this.getUrl('linkedin'), '', "width=620,height=620,resizable=yes,scrollbars=yes");
						break;
					case 'WS':
						window.open(this.getUrl('whatsapp'), '', "width=620,height=620,resizable=yes,scrollbars=yes");
						break;
					case 'X':
						window.open(this.getUrl('twitter'), '', "width=620,height=620,resizable=yes,scrollbars=yes");
						break;
					case 'COPYLINK':
						navigator.clipboard.writeText(document.location.href);
						break;

					default:
				}
			},
			getHelpItems() {
				var ret = [];
				ret.push({ label: 'Inicio', key: 'INICIO', href: this.authenticate.homeUrl(), icon: 'fas fa-home', target: '_blank' });
				ret.push({ label: 'Bienvenida', key: 'BIENVENIDA', icon: 'fas fa-comment-alt' });

				if (this.hasNativeShare()) {
					ret.push({ separator: true });
					ret.push({ label: 'Insertar (embeber)', key: 'EMBED', icon: 'fas fa-link' });
				}

				if (!this.helpLinks) {
					return ret;
				}

				if (this.helpLinks.ReadGuideLink || this.helpLinks.UploadGuideLink) {
					ret.push({ separator: true });
				}
				if (this.helpLinks.ReadGuideLink) {
					ret.push(this.buildHelpLinkItem(this.helpLinks.ReadGuideLink, 'GUIA-USO', 'fas fa-book'));
				}
				if (this.helpLinks.TableGuideLink && this.Use.UsePivot) {
					ret.push(this.buildHelpLinkItem(this.helpLinks.TableGuideLink, 'GUIA-TABLA', 'fas fa-file-pdf'));
				}
				if (this.helpLinks.UploadGuideLink) {
					ret.push(this.buildHelpLinkItem(this.helpLinks.UploadGuideLink, 'GUIA-CARGA', 'fas fa-book'));
				}

				if ((this.isAdminReader && (this.helpLinks.AdminGuideLink || this.helpLinks.AdminPacksGuideLink || this.helpLinks.AdminLogsGuideLink))
					|| (this.isAdminMaster && this.helpLinks.AdminLogsGuideLink)) {
					ret.push({ separator: true });
					if (this.isAdminReader && this.helpLinks.AdminGuideLink) {
						ret.push(this.buildHelpLinkItem(this.helpLinks.AdminGuideLink, 'GUIA-USUARIOS', 'fas fa-file-pdf'));
					}
					if (this.isAdminReader && this.helpLinks.AdminPacksGuideLink) {
						ret.push(this.buildHelpLinkItem(this.helpLinks.AdminPacksGuideLink, 'GUIA-PAQUETES', 'fas fa-file-pdf'));
					}
					if (this.isAdminMaster && this.helpLinks.AdminLogsGuideLink) {
						ret.push(this.buildHelpLinkItem(this.helpLinks.AdminLogsGuideLink, 'GUIA-REGISTROS', 'fas fa-file-pdf'));
					}
				}

				if (this.helpLinks.TutorialsLink) {
					ret.push({ separator: true });
					ret.push(this.buildHelpLinkItem(this.helpLinks.TutorialsLink, 'TUTORIALES', 'fab fa-youtube'));
				}
				if (this.helpLinks.AboutLink) {
					ret.push({ separator: true });
					ret.push(this.buildHelpLinkItem(this.helpLinks.AboutLink, 'ABOUT', 'fas fa-question-circle'));
				}
				if (this.helpLinks.ContactLink) {
					ret.push({ separator: true });
					ret.push(this.buildHelpLinkItem(this.helpLinks.ContactLink, 'CONTACTO', 'fas fa-comments'));
				}
				return ret;
			},
			buildHelpLinkItem(link, key, icon) {
				return { label: link.Caption, key: key, icon: icon, href: link.Url, target: '_blank' };
			},
			helpSelected(item) {
				if (item.key === 'BIENVENIDA') {
					this.showTutorial();
				}
				if (item.key === 'EMBED') {
					this.showEmbeddedMapPopUp();
				}
			},
			// No es computed: loginUrl() lee estado global no reactivo y un valor cacheado queda desactualizado
			getLoginItems() {
				var ret = [];
				ret.push({ label: 'Ingresar', key: 'LOGIN', href: this.authenticate.backofficeUrl() });
				ret.push({ label: 'Registrarse', key: 'REGISTER', href: this.authenticate.registerUrl() });
				return ret;
			},
			loginSelected(item) {
				switch (item.key) {
					case 'LOGIN':
						this.authenticate.redirectLogin();
						break;
					case 'REGISTER':
						this.authenticate.redirectRegister();
						break;
					default:
				}
			},
			userSelected(item) {
				switch (item.key) {
					case 'BACKOFFICE':
						this.authenticate.redirectBackoffice();
						break;
					case 'ADMIN':
						this.authenticate.redirectAdmin();
						break;
					case 'LOGOFF':
						this.authenticate.logoff();
						break;
					default:
				}
			},
			dropDownOpened() {
				var loc = this;
				setTimeout(() => {
					// La biblioteca se descarga sin bloquear la página: si todavía no llegó, inicializa los botones por su cuenta al cargar.
					if (typeof a2a !== 'undefined') {
						a2a.init_all();
					}
				}, 100);			},
			toggleLabels() {
				window.SegMap.ToggleShowLabels();
			},
			setFavorite() {
				alert('no implementado');
			},
			setMode(mode) {
				window.SegMap.SetSelectionMode(mode);
			},
			// Dibujar requiere una cuenta: las anotaciones se guardan en la cuenta de quien las hace.
			annotationSelected(item) {
				if (!this.user.Logged) {
					window.Popups.AnnotationsLogin.show();
					return;
				}
				if (item.key === PANEL_KEY) {
					this.toggleAnnotationsPanel();
					return;
				}
				if (item.key === AnnotationTypes.VIEW) {
					this.saveView();
					return;
				}
				this.toolbarStates.annotationDestination = DESTINATION_LIST;
				this.setMode(item.key);
			},
			// «Anotaciones» abre el panel; si ya está a la vista, lo cierra.
			toggleAnnotationsPanel() {
				if (this.isAnnotationsPanelVisible) {
					window.SegMap.Annotations.HidePanel();
					return;
				}
				window.SegMap.Annotations.ShowPanel().catch(function (error) {
					err.errDialog('GetLists', 'cargar las anotaciones', error);
				});
			},
			// Guardar vista no es una herramienta de dibujo: toma la dirección actual y pide los datos en un popup.
			saveView() {
				window.SegMap.Annotations.SaveView().catch(function (error) {
					err.errDialog('CreateItem', 'guardar la vista', error);
				});
			},
			annotationTypeItem(type) {
				return { label: AnnotationTypes.ACTION_LABELS[type], key: type, icon: AnnotationTypes.ICONS[type] };
			},
			// Comentar funciona sin sesión: el elemento se envía al buzón de la cartografía, no a una lista.
			receptionSelected(item) {
				if (item.key === RECEIVED_KEY) {
					window.SegMap.Annotations.ShowReceived().catch(function (error) {
						err.errDialog('GetReceivedItems', 'cargar los comentarios recibidos', error);
					});
					return;
				}
				if (item.key === 'PAN') {
					this.setMode('PAN');
					return;
				}
				this.toolbarStates.annotationDestination = DESTINATION_RECEPTION;
				this.setMode(item.key);
			},
			isModeSelected(mode) {
				return this.toolbarStates.selectionMode === mode;
			},
			getActive(mode) {
				if (this.isModeSelected(mode)) {
					return ' is-selected';
				}
				return '';
			},
		},
		computed: {
			Use() {
				return this.config;
			},
			// Estado de deshacer y rehacer publicado por UndoHistory.
			history() {
				return this.toolbarStates.history;
			},
			undoTitle() {
				return this.history.UndoLabel + ' (Ctrl+Z)';
			},
			redoTitle() {
				return this.history.RedoLabel + ' (Ctrl+Y)';
			},
			hasTableMetrics() {
				return TableLink.TableMetrics(this.metrics).length > 0;
			},
			Embedded() {
				return window.Embedded;
			},
			basemapMetrics() {
				return this.toolbarStates.basemapMetrics;
			},
			hasConfiguration() {
				return (this.config && !this.isEmptyObject(this.config));
			},
			helpLinks() {
				if (this.config) {
					return this.config.Help;
				} else {
					return {};
				}
			},
		captureItems() {
			var ret = [];
			ret.push({ label: 'Guardar como JPG', key: 'JPG' });
			ret.push({ label: 'Guardar como PNG', key: 'PNG' });
			ret.push({ separator: true });
			ret.push({ label: 'Guardar como PDF', key: 'PDF' });
			ret.push({ label: 'Guardar como PDF (apaisado)', key: 'PDFA' });
			return ret;
		},
 			shareItems() {
					var ret = [];
					// opciones
					ret.push({ label: 'Copiar link', key: 'COPYLINK', icon: 'fas fa-copy', liClass: '', aClass: 'a2a_button_copy_link' });
					ret.push({ label: 'Insertar (embeber)', key: 'EMBED', icon: 'fas fa-link' });
					ret.push({ separator: true });
					ret.push({ label: 'X', key: 'X', icon: 'X', liClass: '', aClass: 'a2a_button_twitter' });
					ret.push({ label: 'Facebook', key: 'FACEBOOK', icon: 'fab fa-facebook', liClass: '', aClass: 'a2a_button_facebook' });
					ret.push({ label: 'LinkedIn', key: 'LINKEDIN', icon: 'fab fa-linkedin', liClass: '', aClass: 'a2a_button_linkedin' });
					ret.push({ label: 'WhatsApp', key: 'WS', icon: 'fab fa-whatsapp', liClass: '', aClass: 'a2a_button_whatsapp' });

					return ret;
			},
			authenticate() {
				return authentication;
			},
			isAdminReader() {
				return this.user.Privileges === 'A' || this.user.Privileges === 'E' || this.user.Privileges === 'L';
			},
			isAdminMaster() {
				return this.user.Privileges === 'A';
			},
			userItems() {
				var ret = [];
				ret.push({ label: 'Mis cartografías', key: 'BACKOFFICE', href: '/users' });
				if (this.isAdminReader) {
					ret.push({ label: 'Administración', key: 'ADMIN', href: '/admins' });
				}
				ret.push({ separator: true });
				ret.push({ label: 'Cerrar sesión', key: 'LOGOFF' });
				return ret;
			},
			userTooltip() {
				if (!this.user.Logged) {
					return '';
				}
				var ret = this.user.Firstname + ' ' + this.user.Lastname;
				ret = ret.trim();
				if (ret) {
					ret += '\n';
				}
				ret += this.user.User;
				return ret;
			},
			userPicture() {
				if (!this.user.Logged) {
					return '';
				}
				return this.user.Picture;
			},
			annotationsIcon() {
				return AnnotationTypes.ANNOTATIONS_ICON;
			},
			isAnnotationModeActive() {
				return ANNOTATION_MODES.indexOf(this.toolbarStates.selectionMode) !== -1;
			},
			isReceptionModeActive() {
				return this.isAnnotationModeActive && this.toolbarStates.annotationDestination === DESTINATION_RECEPTION;
			},
			isListModeActive() {
				return this.isAnnotationModeActive && this.toolbarStates.annotationDestination !== DESTINATION_RECEPTION;
			},
			reception() {
				var policy = null;
				if (this.work && this.work.Current) {
					policy = this.work.Current.Reception;
				}
				return new ReceptionPolicy(policy);
			},
			receptionItems() {
				var ret = [];
				var types = this.reception.MenuTypes();
				for (var n = 0; n < types.length; n++) {
					ret.push(this.annotationTypeItem(types[n]));
				}
				if (this.canSeeReceived) {
					ret.push({ separator: true });
					ret.push({ label: 'Ver elementos recibidos', key: RECEIVED_KEY, icon: 'fas fa-inbox' });
				}
				if (this.isReceptionModeActive) {
					ret.push({ separator: true });
					ret.push({ label: 'Dejar de comentar', key: 'PAN', icon: 'fas fa-times' });
				}
				return ret;
			},
			canSeeReceived() {
				return this.reception.CanSeeReceived(!!this.work && !!this.work.Current && !!this.work.Current.CanEdit);
			},
			isAnnotationsPanelVisible() {
				return this.toolbarStates.annotationsPanelOpen && this.toolbarStates.leftPanelVisible;
			},
			annotationItems() {
				var ret = [{ label: 'Anotaciones', key: PANEL_KEY, icon: this.annotationsIcon }, { separator: true }];
				for (var n = 0; n < ANNOTATION_MODES.length; n++) {
					ret.push(this.annotationTypeItem(ANNOTATION_MODES[n]));
				}
				ret.push({ separator: true });
				ret.push(this.annotationTypeItem(AnnotationTypes.VIEW));
				if (this.isListModeActive) {
					ret.push({ separator: true });
					ret.push({ label: 'Dejar de anotar', key: 'PAN', icon: 'fas fa-times' });
				}
				return ret;
			},
			selectionModes() {
				var ret = [];
				if (this.frame && this.frame.Zoom >= 10) {
					ret.push(
						{ Action: 'BUFFER', Name: 'Seleccionar una zona circular: clic en el centro y clic en el borde.', Icon: 'fa fa-circle-notch' });
				}
				return ret;
			}
		},
		watch: {
			'toolbarStates.tutorialOpened'(opened) {
				this.$refs.Tour.toggleModal();
			},
			'toolbarStates.selectionMode'(mode) {

				window.SegMap.EndSelecting();
				window.SegMap.StopDrawing();

				switch (mode) {
					case 'PAN':
						// go back to default mode
						window.SegMap.MapsApi.Annotations.setMode('select');
						window.SegMap.StartClickSelecting();
						break;
					case 'BUFFER':
						// startCircleMode
						window.SegMap.MapsApi.Annotations.setMode('select');
						window.SegMap.BeginDrawingCircle();
						break;
					case 'MARKER':
						// Annotations se ocupa del cursor
						window.SegMap.MapsApi.Annotations.setMode('draw-marker');
						break;
					case 'LINE':
						window.SegMap.MapsApi.Annotations.setMode('draw-polyline');
						break;
					case 'POLYGON':
						window.SegMap.MapsApi.Annotations.setMode('draw-polygon');
						break;
					case 'COMMENT':
						window.SegMap.MapsApi.Annotations.setMode('draw-comment');
						break;
				}
			}
		}
	};
</script>

<style scoped>
	.rel {
		position: relative;
	}
	.summaryToolbar {
		background-color: transparent;
		font-size: 24px;
		display: block;
		padding: 8px;
		position: absolute;
		top: 12px;
		z-index: 1000;
		right: 12px;
		border: 0px solid transparent;
	}
	.avatar {
		height: 40px;
		width: 40px;
		border-radius: 20px;
		margin-top: -6px !important;
		margin: -5px;
	}
</style>

