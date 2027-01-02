<template>
  <div style="height: 100%">
    <div style="height: 100%">
      <div id="panMain" class="split split-horizontal" style="overflow-y: hidden;">
        <sidebar v-if="this.Work" @collapse="onCollapse" class=""></sidebar>
      </div>
      <div id="panRight" class="split split-horizontal" style="overflow-y: hidden; position: relative">
        <div class="mainPanel" style="margin-top: 55px;">
          <app-main v-if="this.Work"></app-main>
        </div>
      </div>
    </div>
    <work-strips v-if="Work && isNarrow" />
    <Topbar v-if="this.Work" style="padding-left: 0px !important;" />
    <notice-changes-v5 ></notice-changes-v5>
    <invoker ref="invoker"></invoker>
  </div>
</template>

<script>
import AppMain from './AppMain';
import Sidebar from './Sidebar';
import Topbar from './Topbar';
import WorkStrips from './WorkStrips';
import narrowScreen from '@/common/mixins/narrowScreen';
import Split from 'split.js';
import NoticeChangesV5 from './NoticeChangesV5';

export default {
  name: 'layout',
  mixins: [narrowScreen],
  components: {
    WorkStrips,
    Sidebar,
    Topbar,
    AppMain,
		NoticeChangesV5
  },
  mounted() {
    var workId = this.$route.params.workId;
    var router = this.$router;
    var currentRoute = this.$route;

    var needsRedirect = !currentRoute.params.datasetId
      && currentRoute.path === '/cartographies/' + workId;

    var bindPromise = window.Db.BindWork(workId);

    if (needsRedirect) {
      bindPromise.then(function () {
        var datasets = window.Context.CurrentWork.Datasets;
        if (datasets && datasets.length > 0) {
          var firstDataset = datasets[0];
          router.replace('/cartographies/' + workId + '/datasets/' + firstDataset.properties.Id + '/data');
        } else {
          router.replace('/cartographies/' + workId + '/newDataset');
        }
      });
    }

    this.$refs.invoker.doMessage('Obteniendo cartografía', window.Db,
      window.Db.BindWork,
      workId);

    Split(['#panMain', '#panRight'], {
      sizes: [25, 75],
      minSize: 150,
      gutterSize: 4
    });
  },
  watch: {
    '$route.params.workId'(workId) {
      var router = this.$router;
      window.Db.BindWork(workId).then(function () {
        var datasets = window.Context.CurrentWork.Datasets;
        if (datasets && datasets.length > 0) {
          router.replace('/cartographies/' + workId + '/datasets/' + datasets[0].properties.Id + '/data');
        } else {
          router.replace('/cartographies/' + workId + '/newDataset');
        }
      });
    },
    '$route.params.datasetId'(datasetId) {
      window.Db.BindDataset(datasetId);
    }
  },

	data() {
		return {
			collapsed: false
			};
	},
  computed: {
    sidebar() {
      return this.$store.state.app.sidebar;
    },
    Work () { return window.Context.CurrentWork; },
    device() {
      return this.$store.state.app.device;
    },
    classObj() {
      return {
        hideSidebar: !this.sidebar.opened,
        withoutAnimation: this.sidebar.withoutAnimation,
        mobile: this.device === 'mobile'
      };
    }
  },
  methods: {
    handleClickOutside() {
      this.$store.dispatch('CloseSideBar', { withoutAnimation: false });
    },
		onCollapse(collapsed) {
      this.collapsed = collapsed;
    },
  }
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>


	#mainPanel {
		padding-left: 250px;
	}
	#mainPanel.collapsed {
	padding-left: 0px;
	}

	/* En pantallas angostas WorkStrips reemplaza a la barra lateral. Split.js fija los anchos en cada elemento. */
	@media (max-width: 768px) {
		#panMain,
		::v-deep .gutter {
			display: none;
		}

		#panRight {
			width: 100% !important;
			top: 96px;
			height: calc(100% - 96px);
		}
	}
</style>
