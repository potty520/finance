<template>
  <div class="page-container">
    <div class="page-header">
      <h2 style="margin:0;">现金流量表</h2>
      <div>
        <el-button type="primary" size="small" @click="onExportExcel">导出Excel</el-button>
        <el-button size="small" @click="onPrint">打印</el-button>
      </div>
    </div>
    <div style="text-align:center;margin:8px 0;font-size:13px;color:#666;">
      <span>年度：<el-input-number v-model="query.fiscalYear" :min="2000" :max="2099" size="small" style="width:100px;margin:0 4px;" /></span>
      <span style="margin-left:16px;">期间：<el-input-number v-model="query.fiscalPeriod" :min="1" :max="12" size="small" style="width:80px;margin:0 4px;" />月</span>
      <el-button type="primary" size="small" style="margin-left:12px;" @click="onQuery">查询</el-button>
    </div>

    <div style="text-align:center;font-size:14px;font-weight:bold;margin:12px 0;">{{ query.fiscalYear }}年 {{ query.fiscalPeriod }}月&emsp;单位：元</div>

    <el-alert v-if="raw.unclassifiedCount" type="warning" :closable="false"
      :title="`${raw.unclassifiedCount} 笔已过账收付款待分类，请在出纳日记账补录现金流项目。`" />
    <el-table :data="displayList" border stripe size="small" :show-header="false" style="width:100%;max-width:900px;margin:0 auto;">
      <el-table-column label="项目" min-width="280">
        <template #default="{ row }">
          <span :style="{fontWeight:row.bold?'bold':'normal',paddingLeft:(row.ind||0)+'em'}">{{ row.name }}</span>
        </template>
      </el-table-column>
      <el-table-column label="行次" width="60" align="center">
        <template #default="{ row }">{{ row.line || '' }}</template>
      </el-table-column>
      <el-table-column label="本期金额" width="140" align="right">
        <template #default="{ row }">
          <span :style="row.bold?{fontWeight:'bold'}:{}">{{ row.amount != null ? row.amount.toLocaleString('zh-CN',{minimumFractionDigits:2,maximumFractionDigits:2}) : '' }}</span>
        </template>
      </el-table-column>
    </el-table>
  </div>
</template>

<script setup>
import { reactive, computed } from 'vue'
import { ElMessage } from 'element-plus'
import request from '@/utils/request'

const query = reactive({ fiscalYear: new Date().getFullYear(), fiscalPeriod: new Date().getMonth() + 1 })
const raw = reactive({})

const displayList = computed(() => {
  if (raw.net == null) return []
  const rows = []
  for (const [key, name] of [
    ['operating', '经营活动'], ['investing', '投资活动'], ['financing', '筹资活动']
  ]) {
    rows.push({ name, bold: true })
    for (const item of raw[key + 'Items'] || []) {
      rows.push({ name: item.name, amount: Number(item.amount), ind: 1 })
    }
    rows.push({ name: name + '现金流量净额', amount: Number(raw[key]), bold: true })
  }
  if (raw.unclassifiedCount) {
    rows.push({ name: '未分类现金流', amount: Number(raw.unclassified), bold: true })
  }
  rows.push({ name: '日记账现金净流量', amount: Number(raw.net), bold: true })
  return rows
})

const onQuery = async () => {
  const res = await request({ url: '/report/cashFlow', method: 'post',
    data: { fiscalYear: String(query.fiscalYear), fiscalPeriod: query.fiscalPeriod } })
  Object.assign(raw, res.data || {})
}

const onExportExcel = async () => {
  try {
    const token = localStorage.getItem('token')
    const resp = await fetch('/api/report/export/excel/cashFlow', {
      method: 'POST', headers: { 'Content-Type': 'application/json', 'Authorization': 'Bearer ' + token },
      body: JSON.stringify({ fiscalYear: String(query.fiscalYear), fiscalPeriod: query.fiscalPeriod })
    })
    const blob = await resp.blob()
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a'); a.href = url; a.download = `现金流量表_${query.fiscalYear}_${query.fiscalPeriod}.xlsx`
    document.body.appendChild(a); a.click(); document.body.removeChild(a)
    URL.revokeObjectURL(url); ElMessage.success('导出成功')
  } catch (e) { ElMessage.error('导出失败') }
}

const onPrint = async () => {
  try {
    const token = localStorage.getItem('token')
    const resp = await fetch('/api/report/export/print/cashFlow', {
      method: 'POST', headers: { 'Content-Type': 'application/json', 'Authorization': 'Bearer ' + token },
      body: JSON.stringify({ fiscalYear: String(query.fiscalYear), fiscalPeriod: query.fiscalPeriod })
    })
    const html = await resp.text()
    const w = window.open('', '_blank')
    w.document.write(html); w.document.close()
  } catch (e) { ElMessage.error('打印失败') }
}

onQuery()
</script>
