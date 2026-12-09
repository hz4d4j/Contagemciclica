/**
 * Catalyst (REST API) implementation of all data operations.
 * This module is only imported when VITE_APP_MODE === 'catalyst'.
 * It never imports Supabase — the browser talks only to the REST backend.
 */
import { addMonths, buildSchedule, scheduleInputFor } from '../lib/countSchedule'
import { buildHistoryRows } from '../lib/historyRows'
import { catalystApi } from './catalystApi'

function todayIso() {
  const now = new Date()
  return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`
}

export async function saveImportedBases(parsedBases) {
  return catalystApi.saveImportedBases(parsedBases)
}

export async function listPlansInMonth(year, month) {
  return catalystApi.listPlansInMonth(year, month)
}

export async function listPlansOnDate(date) {
  return catalystApi.listPlansOnDate(date)
}

export async function rebuildSchedule() {
  const [bases, costs, lastHistoryDateByPn, completed] = await Promise.all([
    catalystApi.listBases(),
    loadItemCosts(),
    loadLastHistoryCountDates(),
    catalystApi.loadCountHistory(),
  ])
  const abcByPn = new Map(costs.map((cost) => [cost.pn, cost.abc]))
  const itemsByBase = await Promise.all(bases.map(async (base) => {
    const items = await catalystApi.listBaseItems(base.id)
    return items.map((item) => ({
      ...scheduleInputFor(item, abcByPn, lastHistoryDateByPn),
      base_id: base.id,
    }))
  }))
  const items = itemsByBase.flat()
  const baseByItem = new Map(items.map((item) => [item.id, item.base_id]))
  const occupied = {}
  const seenPlans = new Set()
  for (const plan of completed) {
    if (seenPlans.has(plan.id)) continue
    seenPlans.add(plan.id)
    const day = plan.scheduled_date.slice(0, 10)
    occupied[day] = (occupied[day] ?? 0) + 1
  }
  const startDate = todayIso()
  const schedule = buildSchedule({ items, startDate, endDate: addMonths(startDate, 6), occupied })
  const rows = schedule.map((entry) => ({ ...entry, base_id: baseByItem.get(entry.item_id) }))
  const result = await catalystApi.rebuildSchedule(rows, bases.map((base) => base.id))
  return result.scheduled
}

export async function completeItemCount(plan, item, details, operatorName) {
  return catalystApi.completeItemCount(plan, item, details, operatorName)
}

export async function loadHistoryRows() {
  const [completedPlans, importedRows] = await Promise.all([catalystApi.loadCountHistory(), catalystApi.loadImportedHistory()])
  return buildHistoryRows(importedRows, completedPlans)
}

export async function saveHistoryRows(rows) {
  const result = await catalystApi.saveHistoryRows(rows)
  return result.count
}

export async function addHistoryRow(row) {
  return catalystApi.addHistoryRow(row)
}

export async function loadLastHistoryCountDates() {
  return catalystApi.loadLastHistoryCountDates()
}

export async function loadItemCosts() {
  return catalystApi.loadItemCosts()
}

export async function saveItemCosts(rows) {
  const result = await catalystApi.saveItemCosts(rows)
  return result.count
}

export async function loadCompletedResults() {
  const completed = await catalystApi.loadCountHistory()
  return completed.flatMap((plan) =>
    (plan.count_results || []).map((r) => ({
      system_qty: r.system_qty,
      counted_qty: r.counted_qty,
      count_plans: {
        id: plan.id,
        scheduled_date: plan.scheduled_date,
        status: 'completed',
        count_bases: { name: 'Base' },
      },
    })),
  )
}

export async function updateHistoryRow(row, values) {
  return catalystApi.updateHistoryRow(row, values)
}

export async function savePositionCheck(check) {
  return catalystApi.savePositionCheck(check)
}

export async function updatePositionCheck(id, check) {
  return catalystApi.updatePositionCheck(id, check)
}

export async function listBaseItems(baseId) {
  return catalystApi.listBaseItems(baseId)
}

export async function changePendingPlanItem(planId, itemId) {
  return catalystApi.changePendingPlanItem(planId, itemId)
}

export async function listCountItems() {
  return catalystApi.listCountItems()
}

export async function listPositionChecks() {
  return catalystApi.listPositionChecks()
}
