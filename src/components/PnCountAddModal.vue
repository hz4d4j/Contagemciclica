<template>
  <div>
    <div class="modal-backdrop fade show"></div>
    <div class="modal fade show d-block" tabindex="-1" role="dialog" aria-modal="true" aria-labelledby="pnAddTitle">
      <div class="modal-dialog modal-lg modal-dialog-centered modal-dialog-scrollable">
        <div class="modal-content">
          <div class="modal-header">
            <h2 id="pnAddTitle" class="modal-title h5">Adicionar contagem de PN</h2>
            <button type="button" class="btn-close" aria-label="Fechar" :disabled="saving" @click="emit('close')"></button>
          </div>
          <div class="modal-body">
            <p class="small text-body-secondary mb-3">
              A contagem entra no histórico e passa a valer também para o gráfico Variação Física x QAD.
            </p>
            <div class="row g-3">
              <div class="col-md-4">
                <label for="pnAddPn" class="form-label fw-semibold">PN</label>
                <input id="pnAddPn" v-model.trim="form.pn" type="text" class="form-control font-monospace" :disabled="saving" />
              </div>
              <div class="col-md-8">
                <label for="pnAddDescription" class="form-label fw-semibold">Descrição</label>
                <input id="pnAddDescription" v-model.trim="form.description" type="text" class="form-control" :disabled="saving" />
              </div>
              <div class="col-md-4">
                <label for="pnAddDate" class="form-label fw-semibold">Data</label>
                <input id="pnAddDate" v-model="form.date" type="date" class="form-control" :disabled="saving" />
              </div>
              <div class="col-md-4">
                <label for="pnAddMom" class="form-label fw-semibold">Saldo MOM</label>
                <input id="pnAddMom" v-model="form.systemMom" type="number" step="any" inputmode="decimal" class="form-control text-end" :disabled="saving" />
              </div>
              <div class="col-md-4">
                <label for="pnAddQad" class="form-label fw-semibold">Saldo QAD</label>
                <input id="pnAddQad" v-model="form.systemQad" type="number" step="any" inputmode="decimal" class="form-control text-end" :disabled="saving" />
              </div>
              <div class="col-md-4">
                <label for="pnAddCounted" class="form-label fw-semibold">Físico contado</label>
                <input id="pnAddCounted" v-model="form.countedQty" type="number" step="any" inputmode="decimal" class="form-control text-end" :disabled="saving" />
              </div>
              <div class="col-md-4">
                <label for="pnAddAdjustment" class="form-label fw-semibold">Ajustado OK/NOK</label>
                <select id="pnAddAdjustment" v-model="form.adjustment" class="form-select" :disabled="saving">
                  <option value="">Sem ajuste</option>
                  <option value="OK">OK</option>
                  <option value="NOK">NOK</option>
                </select>
              </div>
              <div class="col-md-8">
                <label for="pnAddNote" class="form-label fw-semibold">Status/Observação</label>
                <input id="pnAddNote" v-model.trim="form.statusNote" type="text" class="form-control" :disabled="saving" />
              </div>
            </div>
            <div v-if="validationMessage" class="form-text mt-3">{{ validationMessage }}</div>
            <div v-if="errorMessage" class="alert alert-danger mt-3 mb-0" role="alert">{{ errorMessage }}</div>
          </div>
          <div class="modal-footer">
            <button type="button" class="btn btn-outline-secondary" :disabled="saving" @click="emit('close')">Cancelar</button>
            <button type="button" class="btn btn-primary" :disabled="!isValid || saving" @click="submit">
              <span v-if="saving" class="spinner-border spinner-border-sm me-1" aria-hidden="true"></span>
              Adicionar contagem
            </button>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { computed, reactive, ref } from 'vue'
import { addHistoryRow } from '../apis/countApi'

const emit = defineEmits(['close', 'saved'])

const form = reactive({
  pn: '',
  description: '',
  date: new Date().toISOString().slice(0, 10),
  systemMom: '',
  systemQad: '',
  countedQty: '',
  adjustment: '',
  statusNote: '',
})
const saving = ref(false)
const errorMessage = ref('')

function toNumber(raw) {
  if (raw === '' || raw === null || raw === undefined) return null
  const value = Number(raw)
  return Number.isFinite(value) ? value : null
}

const validationMessage = computed(() => {
  if (!form.pn) return 'Informe o PN.'
  if (!form.date) return 'Informe a data da contagem.'
  if (toNumber(form.systemMom) === null) return 'Informe o saldo MOM.'
  if (toNumber(form.countedQty) === null) return 'Informe a quantidade física contada.'
  return ''
})
const isValid = computed(() => !validationMessage.value)

async function submit() {
  if (!isValid.value) return
  saving.value = true
  errorMessage.value = ''
  try {
    await addHistoryRow({
      pn: form.pn,
      description: form.description,
      date: form.date,
      systemMom: toNumber(form.systemMom),
      systemQad: toNumber(form.systemQad),
      countedQty: toNumber(form.countedQty),
      adjustment: form.adjustment || null,
      statusNote: form.statusNote || null,
    })
    emit('saved')
  } catch (error) {
    errorMessage.value = `Não foi possível adicionar a contagem: ${error.message}`
  } finally {
    saving.value = false
  }
}
</script>
