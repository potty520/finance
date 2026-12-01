<template>
  <div class="page-container">
    <div class="page-header">
      <h2 style="margin:0;">资产负债表（企业会计准则）</h2>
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

    <div style="text-align:center;font-size:14px;font-weight:bold;margin:12px 0;">{{ query.fiscalYear }}年 {{ query.fiscalPeriod }}月 {{ query.fiscalDay }}日&emsp;单位：元</div>

    <!-- 国标双列资产负债表 -->
    <el-alert v-if="raw.balanceDifference" type="error" :closable="false"
      :title="`资产负债表不平，期末差额 ${raw.balanceDifference.toFixed(2)} 元`" />
    <el-table :data="displayList" border stripe size="small" :show-header="true" style="width:100%;max-width:1100px;margin:0 auto;">
      <el-table-column label="资产" min-width="190">
        <template #default="{ row }">
          <span :style="{fontWeight:row.ab?'bold':'normal',paddingLeft:(row.ind||0)+'em'}">{{ row.an || '' }}</span>
        </template>
      </el-table-column>
      <el-table-column label="行次" width="45" align="center">
        <template #default="{ row }">{{ row.al || '' }}</template>
      </el-table-column>
      <el-table-column label="期末余额" width="130" align="right">
        <template #default="{ row }">
          <span :style="row.ab?{fontWeight:'bold'}:{}">{{ row.ae != null ? row.ae.toLocaleString('zh-CN',{minimumFractionDigits:2,maximumFractionDigits:2}) : '' }}</span>
        </template>
      </el-table-column>
      <el-table-column label="期初余额" width="130" align="right">
        <template #default="{ row }">
          <span>{{ row.ab0 != null ? row.ab0.toLocaleString('zh-CN',{minimumFractionDigits:2,maximumFractionDigits:2}) : '' }}</span>
        </template>
      </el-table-column>
      <el-table-column label="负债和所有者权益" min-width="190">
        <template #default="{ row }">
          <span :style="{fontWeight:row.lb?'bold':'normal',paddingLeft:(row.ind||0)+'em'}">{{ row.ln || '' }}</span>
        </template>
      </el-table-column>
      <el-table-column label="行次" width="45" align="center">
        <template #default="{ row }">{{ row.ll || '' }}</template>
      </el-table-column>
      <el-table-column label="期末余额" width="130" align="right">
        <template #default="{ row }">
          <span :style="row.lb?{fontWeight:'bold'}:{}">{{ row.le != null ? row.le.toLocaleString('zh-CN',{minimumFractionDigits:2,maximumFractionDigits:2}) : '' }}</span>
        </template>
      </el-table-column>
      <el-table-column label="期初余额" width="130" align="right">
        <template #default="{ row }">
          <span>{{ row.lb0 != null ? row.lb0.toLocaleString('zh-CN',{minimumFractionDigits:2,maximumFractionDigits:2}) : '' }}</span>
        </template>
      </el-table-column>
    </el-table>
  </div>
</template>

<script setup>
import { reactive, computed } from 'vue'
import { ElMessage } from 'element-plus'
import request from '@/utils/request'

const query = reactive({ fiscalYear: new Date().getFullYear(), fiscalPeriod: new Date().getMonth() + 1, fiscalDay: 30 })

const raw = reactive({ items: [], balanceDifference: 0 })

const displayList = computed(() => {
  if (!raw.items.length) return []
  const total = (items, field) => items.reduce((sum, item) => sum + Number(item[field] || 0), 0)
  const groups = [
    ['资产', raw.items.filter(item => item.type === 'asset')],
    ['负债', raw.items.filter(item => item.category === 'LIAB')],
    ['所有者权益', raw.items.filter(item => item.category === 'EQUITY')]
  ]
  const rows = (sections) => sections.flatMap(([name, items]) => [
    { name, bold: true },
    ...items.filter(item => Number(item.endBalance) || Number(item.beginBalance))
      .map((item, index) => ({ name: item.code + ' ' + item.name, line: index + 1,
        end: Number(item.endBalance), begin: Number(item.beginBalance) })),
    { name: name + '合计', end: total(items, 'endBalance'), begin: total(items, 'beginBalance'), bold: true }
  ])
  const assets = rows(groups.slice(0, 1))
  const right = rows(groups.slice(1))
  const liabEquity = groups.slice(1).flatMap(([, items]) => items)
  right.push({ name: '负债和所有者权益总计', end: total(liabEquity, 'endBalance'),
    begin: total(liabEquity, 'beginBalance'), bold: true })
  return Array.from({ length: Math.max(assets.length, right.length) }, (_, index) => {
    const a = assets[index] || {}
    const b = right[index] || {}
    return { an: a.name, al: a.line, ae: a.end, ab0: a.begin, ab: a.bold,
      ln: b.name, ll: b.line, le: b.end, lb0: b.begin, lb: b.bold }
  })
})

const onQuery = async () => {
  const res = await request({ url: '/report/balanceSheet', method: 'post',
    data: { fiscalYear: String(query.fiscalYear), fiscalPeriod: query.fiscalPeriod } })
  raw.items = res.data?.items || []
  raw.balanceDifference = Number(res.data?.balanceDifference || 0)
  // 推算月末日期
  const d = new Date(query.fiscalYear, query.fiscalPeriod, 0)
  query.fiscalDay = d.getDate()
}

const onExportExcel = async () => {
  try {
    const token = localStorage.getItem('token')
    const resp = await fetch('/api/report/export/excel/balanceSheet', {
      method: 'POST', headers: { 'Content-Type': 'application/json', 'Authorization': 'Bearer ' + token },
      body: JSON.stringify({ fiscalYear: String(query.fiscalYear), fiscalPeriod: query.fiscalPeriod })
    })
    const blob = await resp.blob()
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a'); a.href = url; a.download = `资产负债表_${query.fiscalYear}_${query.fiscalPeriod}.xlsx`
    document.body.appendChild(a); a.click(); document.body.removeChild(a)
    URL.revokeObjectURL(url); ElMessage.success('导出成功')
  } catch (e) { ElMessage.error('导出失败') }
}

const onPrint = async () => {
  try {
    const token = localStorage.getItem('token')
    const resp = await fetch('/api/report/export/print/balanceSheet', {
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
