import { useState } from 'react'
import { AppLayout } from '@/components/AppLayout'
import { useAnalytics } from '@/hooks/useAnalytics'
import { Loader2, TrendingUp, DollarSign, CheckCircle, XCircle, BarChart3, PieChart, MapPin, RefreshCw } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { BarChart, Bar, PieChart as RechartsPieChart, Pie, Cell, XAxis, YAxis, CartesianGrid, Tooltip, Legend, ResponsiveContainer } from 'recharts'
import toast from 'react-hot-toast'

const COLORS = ['#10b981', '#3b82f6', '#f59e0b', '#ef4444', '#8b5cf6']

// Custom label component for pie chart - labels beside the chart with text wrapping
const renderCustomLabel = ({ cx, cy, midAngle, innerRadius, outerRadius, percent, name }: any) => {
  if (percent < 0.05) return null // Hide labels for very small slices
  
  const RADIAN = Math.PI / 180
  const radius = outerRadius + 20 // Position outside the chart
  const x = cx + radius * Math.cos(-midAngle * RADIAN)
  const y = cy + radius * Math.sin(-midAngle * RADIAN)
  
  // Determine text anchor based on position
  const textAnchor = x > cx ? 'start' : 'end'

  // Split name into words for wrapping
  const words = name.split(' ')
  const maxWordsPerLine = 2
  const lines: string[] = []
  
  for (let i = 0; i < words.length; i += maxWordsPerLine) {
    lines.push(words.slice(i, i + maxWordsPerLine).join(' '))
  }

  return (
    <text
      x={x}
      y={y}
      fill="#1e293b"
      textAnchor={textAnchor}
      dominantBaseline="middle"
      fontSize={11}
      fontWeight="600"
      style={{ pointerEvents: 'none' }}
    >
      {lines.map((line, index) => (
        <tspan
          key={index}
          x={x}
          dy={index === 0 ? -(lines.length - 1) * 6 : 12}
          fill="#1e293b"
        >
          {line}
        </tspan>
      ))}
      <tspan x={x} dy="12" fill="#1e293b" fontWeight="700">
        ({(percent * 100).toFixed(0)}%)
      </tspan>
    </text>
  )
}

// Custom label line component
const renderLabelLine = ({ cx, cy, midAngle, innerRadius, outerRadius }: any) => {
  const RADIAN = Math.PI / 180
  const sin = Math.sin(-RADIAN * midAngle)
  const cos = Math.cos(-RADIAN * midAngle)
  const sx = cx + (outerRadius + 5) * cos
  const sy = cy + (outerRadius + 5) * sin
  const mx = cx + (outerRadius + 20) * cos
  const my = cy + (outerRadius + 20) * sin
  const ex = mx + (cos >= 0 ? 1 : -1) * 15
  const ey = my

  return (
    <path
      d={`M${sx},${sy}L${mx},${my}L${ex},${ey}`}
      stroke="#94a3b8"
      fill="none"
      strokeWidth={1.5}
    />
  )
}

export function AnalyticsPage() {
  const currentDate = new Date()
  const [selectedTab, setSelectedTab] = useState<'current' | 'last'>('current')
  
  const currentMonth = currentDate.getMonth() + 1
  const currentYear = currentDate.getFullYear()
  
  const lastMonth = currentMonth === 1 ? 12 : currentMonth - 1
  const lastMonthYear = currentMonth === 1 ? currentYear - 1 : currentYear

  const { analytics: currentAnalytics, loading: currentLoading, refresh: refreshCurrent } = useAnalytics(currentMonth, currentYear)
  const { analytics: lastAnalytics, loading: lastLoading, refresh: refreshLast } = useAnalytics(lastMonth, lastMonthYear)

  const activeAnalytics = selectedTab === 'current' ? currentAnalytics : lastAnalytics
  const loading = selectedTab === 'current' ? currentLoading : lastLoading
  const refresh = selectedTab === 'current' ? refreshCurrent : refreshLast

  // Calculate total deals closed (current + last month)
  const totalDealsClosed = (currentAnalytics?.total_deals_closed || 0) + (lastAnalytics?.total_deals_closed || 0)

  const handleRefresh = async () => {
    try {
      await refresh()
      toast.success('Analytics refreshed successfully!')
    } catch (error: any) {
      toast.error(error.message || 'Failed to refresh analytics')
    }
  }

  const getMonthName = (month: number) => {
    const date = new Date(2000, month - 1, 1)
    return date.toLocaleString('default', { month: 'long' })
  }

  return (
    <AppLayout title="Analytics">
      <div className="p-3 sm:p-4 lg:p-6 bg-gradient-to-br from-slate-50 via-blue-50/30 to-indigo-50/30 min-h-full">
        {/* Header */}
        <div className="flex flex-col gap-3 sm:gap-4 mb-4 sm:mb-6">
          <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
            <div>
              <h1 className="text-xl sm:text-2xl lg:text-3xl font-extrabold bg-gradient-to-r from-indigo-600 to-blue-600 bg-clip-text text-transparent">
                Analytics Dashboard
              </h1>
              <p className="text-xs sm:text-sm text-slate-600 mt-1">Track your deals and performance metrics</p>
            </div>
            <Button 
              onClick={handleRefresh}
              disabled={loading}
              className="gap-2 bg-gradient-to-r from-indigo-600 to-blue-600 hover:from-indigo-700 hover:to-blue-700 text-white shadow-lg shadow-indigo-500/30 w-full sm:w-auto"
            >
              <RefreshCw className={`w-4 h-4 ${loading ? 'animate-spin' : ''}`} />
              <span className="hidden sm:inline">Refresh</span>
              <span className="sm:hidden">Refresh Data</span>
            </Button>
          </div>
        </div>

        {/* Month Tabs */}
        <div className="flex gap-2 mb-4 sm:mb-6 overflow-x-auto pb-2 -mx-3 sm:mx-0 px-3 sm:px-0">
          <button
            onClick={() => setSelectedTab('current')}
            className={`px-4 py-2.5 rounded-xl font-semibold text-sm sm:text-base transition-all whitespace-nowrap shadow-sm ${
              selectedTab === 'current'
                ? 'bg-gradient-to-r from-indigo-600 to-blue-600 text-white shadow-lg shadow-indigo-500/30 scale-105'
                : 'bg-white text-slate-700 hover:bg-slate-50 border border-slate-200'
            }`}
          >
            {getMonthName(currentMonth)} {currentYear}
          </button>
          <button
            onClick={() => setSelectedTab('last')}
            className={`px-4 py-2.5 rounded-xl font-semibold text-sm sm:text-base transition-all whitespace-nowrap shadow-sm ${
              selectedTab === 'last'
                ? 'bg-gradient-to-r from-indigo-600 to-blue-600 text-white shadow-lg shadow-indigo-500/30 scale-105'
                : 'bg-white text-slate-700 hover:bg-slate-50 border border-slate-200'
            }`}
          >
            {getMonthName(lastMonth)} {lastMonthYear}
          </button>
        </div>

        {/* Content */}
        {loading ? (
          <div className="flex items-center justify-center py-16">
            <Loader2 className="w-8 h-8 animate-spin text-indigo-600" />
          </div>
        ) : activeAnalytics ? (
          <AnalyticsContent 
            analytics={activeAnalytics} 
            currentAnalytics={currentAnalytics}
            lastAnalytics={lastAnalytics}
          />
        ) : (
          <div className="bg-white rounded-2xl p-8 text-center">
            <BarChart3 className="w-16 h-16 text-slate-300 mx-auto mb-4" />
            <h3 className="text-lg font-bold text-slate-900 mb-2">No Analytics Data</h3>
            <p className="text-slate-500 mb-4">
              No analytics data available for {getMonthName(selectedTab === 'current' ? currentMonth : lastMonth)}. 
              Start closing deals to see analytics!
            </p>
            <Button onClick={handleRefresh} className="gap-2 bg-indigo-600 hover:bg-indigo-700">
              <RefreshCw className="w-4 h-4" />
              Refresh Data
            </Button>
          </div>
        )}
      </div>
    </AppLayout>
  )
}

function AnalyticsContent({ 
  analytics, 
  currentAnalytics, 
  lastAnalytics 
}: { 
  analytics: any
  currentAnalytics: any
  lastAnalytics: any
}) {
  // Prepare BHK chart data
  const bhkData = [
    { name: '1 BHK', value: analytics.bhk_1_count, fill: COLORS[0] },
    { name: '2 BHK', value: analytics.bhk_2_count, fill: COLORS[1] },
    { name: '3 BHK', value: analytics.bhk_3_count, fill: COLORS[2] },
    { name: '4+ BHK', value: analytics.bhk_4_plus_count, fill: COLORS[3] },
  ]

  // Prepare Furnishing chart data - filter out zero values for pie chart
  const furnishingData = [
    { name: 'Fully Furnished', value: analytics.fully_furnished_count || 0, fill: COLORS[0] },
    { name: 'Semi Furnished', value: analytics.semi_furnished_count || 0, fill: COLORS[1] },
    { name: 'Unfurnished', value: analytics.unfurnished_count || 0, fill: COLORS[2] },
  ].filter(item => item.value > 0) // Filter out zero values

  // Furnishing legend data (always show all, even if zero)
  const furnishingLegend = [
    { name: 'Semi Furnished', value: analytics.semi_furnished_count || 0, color: COLORS[1] },
    { name: 'Fully Furnished', value: analytics.fully_furnished_count || 0, color: COLORS[0] },
    { name: 'Unfurnished', value: analytics.unfurnished_count || 0, color: COLORS[2] },
  ]

  // Format currency
  const formatCurrency = (value: number) => {
    return new Intl.NumberFormat('en-IN', {
      style: 'currency',
      currency: 'INR',
      maximumFractionDigits: 0,
    }).format(value)
  }

  // Calculate totals
  const totalDealsClosed = (currentAnalytics?.total_deals_closed || 0) + (lastAnalytics?.total_deals_closed || 0)
  const dealsClosedLastMonth = lastAnalytics?.total_deals_closed || 0

  return (
    <div className="space-y-6">
      {/* Summary Cards - Total & Last Month */}
      <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 sm:gap-4 mb-4 sm:mb-6">
        <div className="bg-gradient-to-br from-indigo-500 to-blue-600 rounded-2xl p-4 sm:p-6 border-0 shadow-xl shadow-indigo-500/20 transform transition-transform hover:scale-105">
          <div className="flex items-center justify-between mb-3">
            <h3 className="text-xs sm:text-sm font-semibold text-indigo-100">Total Deals Closed</h3>
            <CheckCircle className="w-6 h-6 sm:w-8 sm:h-8 text-white/90" />
          </div>
          <p className="text-3xl sm:text-4xl font-extrabold text-white mb-2">{totalDealsClosed}</p>
          <p className="text-xs sm:text-sm text-indigo-100/90">
            {currentAnalytics?.total_deals_closed || 0} this month + {dealsClosedLastMonth} last month
          </p>
        </div>
        <div className="bg-gradient-to-br from-emerald-500 to-teal-600 rounded-2xl p-4 sm:p-6 border-0 shadow-xl shadow-emerald-500/20 transform transition-transform hover:scale-105">
          <div className="flex items-center justify-between mb-3">
            <h3 className="text-xs sm:text-sm font-semibold text-emerald-100">Deals Closed Last Month</h3>
            <TrendingUp className="w-6 h-6 sm:w-8 sm:h-8 text-white/90" />
          </div>
          <p className="text-3xl sm:text-4xl font-extrabold text-white mb-2">{dealsClosedLastMonth}</p>
          <p className="text-xs sm:text-sm text-emerald-100/90">
            {lastAnalytics?.total_deals_not_closed || 0} not closed last month
          </p>
        </div>
      </div>

      {/* Metrics Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3 sm:gap-4 mb-4 sm:mb-6">
        <MetricCard
          title="Deals Closed This Month"
          value={analytics.total_deals_closed}
          icon={CheckCircle}
          color="emerald"
          subtitle={`${analytics.total_deals_not_closed} not closed`}
        />
        <MetricCard
          title="Total Revenue"
          value={formatCurrency(analytics.total_revenue)}
          icon={DollarSign}
          color="indigo"
          subtitle={`Avg: ${formatCurrency(analytics.avg_rent)}`}
        />
        <MetricCard
          title="Avg Rent"
          value={formatCurrency(analytics.avg_rent)}
          icon={TrendingUp}
          color="blue"
          subtitle="Per property"
        />
        <MetricCard
          title="Success Rate"
          value={`${analytics.total_deals_closed + analytics.total_deals_not_closed > 0 
            ? Math.round((analytics.total_deals_closed / (analytics.total_deals_closed + analytics.total_deals_not_closed)) * 100)
            : 0}%`}
          icon={BarChart3}
          color="amber"
          subtitle="Closed vs Total"
        />
      </div>

      {/* Charts Row */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-3 sm:gap-4 lg:gap-6 mb-4 sm:mb-6">
        {/* BHK Distribution */}
        <div className="bg-white rounded-2xl p-3 sm:p-4 lg:p-6 border border-slate-200 shadow-lg shadow-slate-200/50">
          <h3 className="text-sm sm:text-base lg:text-lg font-bold text-slate-900 mb-3 sm:mb-4 flex items-center gap-2">
            <div className="w-8 h-8 sm:w-10 sm:h-10 rounded-lg bg-gradient-to-br from-indigo-500 to-blue-600 flex items-center justify-center">
              <BarChart3 className="w-4 h-4 sm:w-5 sm:h-5 text-white" />
            </div>
            <span>BHK Distribution</span>
          </h3>
          <div className="w-full" style={{ height: '220px', minHeight: '220px' }}>
            <ResponsiveContainer width="100%" height="100%">
              <BarChart 
                data={bhkData}
                margin={{ top: 10, right: 15, left: 5, bottom: 50 }}
              >
                <CartesianGrid strokeDasharray="3 3" stroke="#e2e8f0" />
                <XAxis 
                  dataKey="name" 
                  tick={{ fontSize: 11, fill: '#64748b' }}
                  angle={-35}
                  textAnchor="end"
                  height={70}
                />
                <YAxis 
                  tick={{ fontSize: 11, fill: '#64748b' }}
                  width={35}
                />
                <Tooltip 
                  contentStyle={{ 
                    fontSize: '12px',
                    padding: '10px',
                    borderRadius: '10px',
                    border: '1px solid #e2e8f0',
                    backgroundColor: 'white',
                    boxShadow: '0 4px 6px rgba(0,0,0,0.1)'
                  }}
                  cursor={{ fill: 'rgba(99, 102, 241, 0.1)' }}
                />
                <Bar dataKey="value" radius={[10, 10, 0, 0]}>
                  {bhkData.map((entry, index) => (
                    <Cell key={`cell-${index}`} fill={entry.fill} />
                  ))}
                </Bar>
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>

        {/* Furnishing Distribution */}
        <div className="bg-white rounded-2xl p-3 sm:p-4 lg:p-6 border border-slate-200 shadow-lg shadow-slate-200/50 relative">
          <div className="flex flex-col sm:flex-row sm:items-start sm:justify-between mb-3 sm:mb-4 gap-3">
            <h3 className="text-sm sm:text-base lg:text-lg font-bold text-slate-900 flex items-center gap-2">
              <div className="w-8 h-8 sm:w-10 sm:h-10 rounded-lg bg-gradient-to-br from-purple-500 to-pink-600 flex items-center justify-center">
                <PieChart className="w-4 h-4 sm:w-5 sm:h-5 text-white" />
              </div>
              <span>Furnishing Distribution</span>
            </h3>
            {/* Legend in top right */}
            <div className="flex flex-row sm:flex-col gap-2 sm:gap-1.5 text-xs sm:text-sm sm:items-end bg-slate-50 rounded-lg p-2 sm:p-0 sm:bg-transparent">
              {furnishingLegend.map((item, index) => (
                <div key={index} className="flex items-center gap-1.5 sm:gap-2">
                  <div 
                    className="w-3 h-3 rounded-full flex-shrink-0 shadow-sm" 
                    style={{ backgroundColor: item.color }}
                  />
                  <span className="text-slate-700 font-medium whitespace-nowrap">
                    <span className="hidden sm:inline">{item.name}: </span>
                    <span className="sm:hidden">{item.name.split(' ')[0]}: </span>
                    <span className="font-bold text-slate-900">{item.value}</span>
                  </span>
                </div>
              ))}
            </div>
          </div>
          {furnishingData.length > 0 ? (
            <div className="w-full" style={{ height: '220px', minHeight: '220px' }}>
              <ResponsiveContainer width="100%" height="100%">
                <RechartsPieChart>
                  <Pie
                    data={furnishingData}
                    cx="50%"
                    cy="50%"
                    labelLine={renderLabelLine}
                    label={renderCustomLabel}
                    outerRadius="70%"
                    innerRadius="35%"
                    fill="#8884d8"
                    dataKey="value"
                  >
                    {furnishingData.map((entry, index) => (
                      <Cell key={`cell-${index}`} fill={entry.fill} stroke="#fff" strokeWidth={2} />
                    ))}
                  </Pie>
                  <Tooltip 
                    contentStyle={{ 
                      fontSize: '12px',
                      padding: '10px',
                      borderRadius: '10px',
                      border: '1px solid #e2e8f0',
                      backgroundColor: 'white',
                      boxShadow: '0 4px 6px rgba(0,0,0,0.1)'
                    }}
                    formatter={(value: any, name: string) => [value, name]}
                  />
                </RechartsPieChart>
              </ResponsiveContainer>
            </div>
          ) : (
            <div className="flex items-center justify-center h-[220px] text-slate-400 bg-slate-50 rounded-xl">
              <p className="text-sm">No furnishing data available</p>
            </div>
          )}
        </div>
      </div>

      {/* Top Combinations */}
      {analytics.top_bhk_furnishing_combos && analytics.top_bhk_furnishing_combos.length > 0 && (
        <div className="bg-white rounded-2xl p-4 sm:p-6 border border-slate-200 shadow-lg shadow-slate-200/50">
          <h3 className="text-base sm:text-lg font-bold text-slate-900 mb-4 flex items-center gap-2">
            <div className="w-8 h-8 sm:w-10 sm:h-10 rounded-lg bg-gradient-to-br from-amber-500 to-orange-600 flex items-center justify-center">
              <TrendingUp className="w-4 h-4 sm:w-5 sm:h-5 text-white" />
            </div>
            <span>Top BHK & Furnishing Combinations</span>
          </h3>
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-3 sm:gap-4">
            {analytics.top_bhk_furnishing_combos.map((combo: any, index: number) => (
              <div
                key={index}
                className="p-3 sm:p-4 bg-gradient-to-br from-slate-50 to-blue-50/30 rounded-xl border border-slate-200 hover:border-indigo-300 transition-all hover:shadow-md"
              >
                <div className="flex items-center justify-between mb-2 flex-wrap gap-2">
                  <span className="font-semibold text-slate-900 text-sm sm:text-base">{combo.combination}</span>
                  <span className="px-2.5 py-1 bg-gradient-to-r from-indigo-500 to-blue-600 text-white rounded-full text-xs sm:text-sm font-bold shadow-sm">
                    {combo.count} {combo.count === 1 ? 'deal' : 'deals'}
                  </span>
                </div>
                <p className="text-xs sm:text-sm text-slate-600">
                  Avg Rent: <span className="font-bold text-indigo-700">{formatCurrency(combo.avgRent)}</span>
                </p>
              </div>
            ))}
          </div>
        </div>
      )}

      {/* Top Locations */}
      {analytics.top_locations && analytics.top_locations.length > 0 && (
        <div className="bg-white rounded-2xl p-4 sm:p-6 border border-slate-200 shadow-lg shadow-slate-200/50">
          <h3 className="text-base sm:text-lg font-bold text-slate-900 mb-4 flex items-center gap-2">
            <div className="w-8 h-8 sm:w-10 sm:h-10 rounded-lg bg-gradient-to-br from-emerald-500 to-teal-600 flex items-center justify-center">
              <MapPin className="w-4 h-4 sm:w-5 sm:h-5 text-white" />
            </div>
            <span>Top Locations</span>
          </h3>
          <div className="space-y-2 sm:space-y-3">
            {analytics.top_locations.map((loc: any, index: number) => (
              <div
                key={index}
                className="flex items-center justify-between p-3 sm:p-4 bg-gradient-to-r from-slate-50 to-emerald-50/30 rounded-xl border border-slate-200 hover:border-emerald-300 transition-all hover:shadow-md"
              >
                <div className="flex items-center gap-2 sm:gap-3 flex-1 min-w-0">
                  <div className="w-8 h-8 sm:w-10 sm:h-10 bg-gradient-to-br from-emerald-500 to-teal-600 rounded-lg flex items-center justify-center flex-shrink-0 shadow-sm">
                    <span className="font-bold text-white text-sm sm:text-base">{index + 1}</span>
                  </div>
                  <div className="min-w-0 flex-1">
                    <p className="font-semibold text-slate-900 text-sm sm:text-base truncate">{loc.location}</p>
                    <p className="text-xs sm:text-sm text-slate-500">{loc.count} {loc.count === 1 ? 'deal' : 'deals'}</p>
                  </div>
                </div>
                <div className="w-24 sm:w-32 bg-slate-200 rounded-full h-2 ml-2 sm:ml-4 flex-shrink-0">
                  <div
                    className="bg-gradient-to-r from-emerald-500 to-teal-600 h-2 rounded-full transition-all shadow-sm"
                    style={{ width: `${(loc.count / analytics.top_locations[0].count) * 100}%` }}
                  />
                </div>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  )
}

function MetricCard({ 
  title, 
  value, 
  icon: Icon, 
  color, 
  subtitle 
}: { 
  title: string
  value: string | number
  icon: any
  color: string
  subtitle?: string
}) {
  const colorClasses = {
    emerald: 'bg-gradient-to-br from-emerald-500 to-teal-600 text-white',
    indigo: 'bg-gradient-to-br from-indigo-500 to-blue-600 text-white',
    blue: 'bg-gradient-to-br from-blue-500 to-cyan-600 text-white',
    amber: 'bg-gradient-to-br from-amber-500 to-orange-600 text-white',
  }

  return (
    <div className="bg-white rounded-2xl p-4 sm:p-6 border border-slate-200 shadow-md shadow-slate-200/30 hover:shadow-lg hover:shadow-slate-300/40 transition-all transform hover:scale-105">
      <div className="flex items-center justify-between mb-3 sm:mb-4">
        <h3 className="text-xs sm:text-sm font-medium text-slate-600">{title}</h3>
        <div className={`w-9 h-9 sm:w-10 sm:h-10 rounded-xl flex items-center justify-center shadow-sm ${colorClasses[color as keyof typeof colorClasses]}`}>
          <Icon className="w-4 h-4 sm:w-5 sm:h-5" />
        </div>
      </div>
      <p className="text-2xl sm:text-3xl font-extrabold text-slate-900 mb-1">{value}</p>
      {subtitle && <p className="text-xs sm:text-sm text-slate-500">{subtitle}</p>}
    </div>
  )
}

