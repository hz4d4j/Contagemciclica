<template>
  <section>
    <!-- Hero banner -->
    <div class="hero-panel position-relative rounded-3 overflow-hidden mb-4 shadow-sm">
      <img
        src="/hero-warehouse-count.webp"
        alt="Corredor de armazém com prateleiras e caixas durante contagem de inventário"
        class="hero-img w-100 h-100 position-absolute top-0 start-0"
      />
      <div class="hero-overlay position-relative p-4 p-md-5">
        <div class="d-flex align-items-center gap-2 mb-2">
          <span class="hero-badge rounded-pill px-3 py-1 small fw-semibold">Contagem Cíclica</span>
        </div>
        <h1 class="h3 mb-1 text-white fw-bold">Painel de contagem cíclica</h1>
        <p class="text-white-50 mb-0 small">
          Escolha a data e confirme a quantidade contada de cada item do dia.
        </p>

        <!-- Daily progress -->
        <div v-if="rows.length" class="mt-3 d-flex align-items-center gap-3">
          <div class="progress hero-progress flex-grow-1" role="progressbar"
               :aria-valuenow="doneCount" aria-valuemin="0" :aria-valuemax="rows.length">
            <div class="progress-bar bg-white" :style="{ width: progressPct + '%' }"></div>
          </div>
          <span class="text-white small fw-semibold text-nowrap">
            {{ doneCount }}/{{ rows.length }} concluídas
          </span>
        </div>
      </div>
    </div>

    <!-- Class frequency cards -->
    <div class="row g-3 mb-4">
      <div v-for="cls in classes" :key="cls.name" class="col-md-4">
        <div class="card class-card h-100 shadow-sm">
          <div class="card-body d-flex align-items-center gap-3">
            <img :src="cls.icon" alt="" class="class-icon" aria-hidden="true" />
            <div>
              <div class="fw-semibold">{{ cls.name }}</div>
              <div class="small text-body-secondary">{{ cls.frequency }}</div>
            </div>
          </div>
        </div>
      </div>
    </div>

    <div class="row g-3 mb-4">
      <div class="col-md-4">
        <label for="countDate" class="form-label fw-semibold">Data da contagem</label>
        <input id="countDate" v-model="selectedDate" type="date" class="form-control" />
      </div>
      <div class="col-md-4">
        <label for="operatorName" class="form-label fw-semibold">Nome do responsável</label>
        <input
          id="operatorName"
          v-model.trim="operatorName"
          type="text"
          class="form-control"
          placeholder="Seu nome"
          @change="rememberOperator"
        />
        <div v-if="!operatorName" class="form-text">Informe o responsável para confirmar as contagens.</div>
      </div>
    </div>

    <DailyCountList
      :key="selectedDate"
      :rows="rows"
      :operator-name="operatorName"
      :loading="loading"
      :load-error="loadError"
      @counted="markCounted"
      @changed="markCounted"
    />
  </section>
</template>

<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { listPlansOnDate, loadItemCosts, loadLastHistoryCountDates } from '../apis/countApi'
import { lastCountedOf } from '../lib/countSchedule'
import DailyCountList from '../components/DailyCountList.vue'

const OPERATOR_KEY = 'contagem-operador'

const classes = [
  { name: 'Classe A', frequency: 'Frequência: Diária ou Semanal', icon: '/icon-class-a.webp' },
  { name: 'Classe B', frequency: 'Frequência: Semanal ou Quinzenal', icon: '/icon-class-b.webp' },
  { name: 'Classe C', frequency: 'Frequência: Mensal ou Trimestral', icon: '/icon-class-c.webp' },
]

function todayIso() {
  const now = new Date()
  return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`
}

const selectedDate = ref(todayIso())
const operatorName = ref(localStorage.getItem(OPERATOR_KEY) ?? '')
const rows = ref([])
const loading = ref(false)
const loadError = ref('')

const doneCount = computed(() => rows.value.filter((row) => row.status === 'completed').length)
const progressPct = computed(() =>
  rows.value.length ? Math.round((doneCount.value / rows.value.length) * 100) : 0,
)

function rememberOperator() {
  localStorage.setItem(OPERATOR_KEY, operatorName.value)
}

async function load() {
  loading.value = true
  loadError.value = ''
  try {
    const [plans, historyDates, costs] = await Promise.all([
      listPlansOnDate(selectedDate.value),
      loadLastHistoryCountDates(),
      loadItemCosts(),
    ])
    const descriptionByPn = new Map(costs.map((cost) => [cost.pn, cost.description]))
    rows.value = plans.map((plan) => ({
      id: plan.id,
      baseId: plan.base_id,
      status: plan.status,
      item: {
        ...plan.count_items,
        description: descriptionByPn.get(plan.count_items.sku) ?? plan.count_items.description,
      },
      lastCountedAt: lastCountedOf(plan.count_items, historyDates),
      result: plan.count_results?.[0] ?? null,
    }))
  } catch (error) {
    rows.value = []
    loadError.value = `Não foi possível carregar as contagens: ${error.message}`
  } finally {
    loading.value = false
  }
}

function markCounted() {
  load()
}

watch(selectedDate, load)
onMounted(load)
</script>

<style scoped>
.hero-panel {
  min-height: 220px;
}

.hero-img {
  object-fit: cover;
  z-index: 0;
}

.hero-overlay {
  z-index: 1;
  background: linear-gradient(100deg, rgba(120, 8, 28, 0.92) 0%, rgba(200, 16, 46, 0.78) 45%, rgba(60, 60, 65, 0.55) 100%);
}

.hero-badge {
  background: rgba(255, 255, 255, 0.16);
  border: 1px solid rgba(255, 255, 255, 0.45);
  color: #fff;
  letter-spacing: 0.04em;
  text-transform: uppercase;
  font-size: 0.72rem;
}

.hero-progress {
  height: 8px;
  background: rgba(255, 255, 255, 0.25);
  max-width: 320px;
}

.class-card {
  transition: transform 0.15s ease, box-shadow 0.15s ease;
}

.class-card:hover {
  transform: translateY(-2px);
  box-shadow: 0 0.5rem 1rem rgba(0, 0, 0, 0.12) !important;
}

.class-icon {
  width: 44px;
  height: 44px;
  object-fit: contain;
  flex-shrink: 0;
}
</style>
