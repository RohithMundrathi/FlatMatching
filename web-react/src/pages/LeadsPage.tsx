import { useEffect, useRef, useState } from 'react'
import { useTranslation } from 'react-i18next'
import { AppLayout } from '@/components/AppLayout'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { CustomSelectStandard } from '@/components/ui/custom-select'
import { Plus, Search, Loader2, Users, Smartphone, Mail, MoreHorizontal, Pencil, Trash2, X, CalendarDays, ChevronDown, ChevronUp, Building, Star, MapPin, CheckCircle2, XCircle, LayoutGrid, List, AlertCircle, Clock } from 'lucide-react'
import { getTenants, createTenant, updateTenant, deleteTenant, calculateMatches } from '@/lib/api'
import { MatchList } from '@/components/MatchList'
import type { Tenant } from '@/lib/database'
import { DealClosureModal } from '@/components/DealClosureModal'
import toast from 'react-hot-toast'
import { getFriendlyError } from '@/lib/error-utils'
import { polyfill } from "mobile-drag-drop"
import { scrollBehaviourDragImageTranslateOverride } from "mobile-drag-drop/scroll-behaviour"
import "mobile-drag-drop/default.css"

export const KANBAN_STAGES = [
  { id: 'new_lead', label: 'New Lead', color: 'bg-blue-500', dot: 'bg-blue-500' },
  { id: 'contacted', label: 'Contacted', color: 'bg-purple-500', dot: 'bg-purple-500' },
  { id: 'needs_analysis', label: 'Needs Analysis', color: 'bg-indigo-500', dot: 'bg-indigo-500' },
  { id: 'viewings_scheduled', label: 'Viewings Scheduled', color: 'bg-pink-500', dot: 'bg-pink-500' },
  { id: 'offer_made', label: 'Offer Made', color: 'bg-amber-500', dot: 'bg-amber-500' },
  { id: 'negotiation', label: 'Negotiation', color: 'bg-orange-500', dot: 'bg-orange-500' },
  { id: 'under_contract', label: 'Under Contract', color: 'bg-emerald-500', dot: 'bg-emerald-500' },
  { id: 'commission_paid', label: 'Commission Paid', color: 'bg-green-600', dot: 'bg-green-600' }
]

export const normalizeStatus = (status: string | null | undefined) => {
  if (!status || status === 'active' || status === 'new') return 'new_lead'
  if (status === 'converted') return 'commission_paid'
  if (KANBAN_STAGES.some(s => s.id === status)) return status
  return 'new_lead'
}


// Filter options
const bhkFilterOptions = [
  { value: '', label: 'All BHK' },
  { value: '1', label: '1 BHK' },
  { value: '2', label: '2 BHK' },
  { value: '3', label: '3 BHK' },
  { value: '4', label: '4 BHK' },
  { value: '5', label: '5 BHK' },
]

const furnishingFilterOptions = [
  { value: '', label: 'All Furnishing' },
  { value: 'fully', label: 'Fully Furnished' },
  { value: 'semi', label: 'Semi Furnished' },
  { value: 'unfurnished', label: 'Unfurnished' },
]

const tenantTypeFilterOptions = [
  { value: '', label: 'All Types' },
  { value: 'family', label: 'Family' },
  { value: 'bachelors', label: 'Bachelors' },
]

const statusFilterOptions = [
  { value: '', label: 'All Status' },
  { value: 'new_lead', label: 'New Lead' },
  { value: 'contacted', label: 'Contacted' },
  { value: 'needs_analysis', label: 'Needs Analysis' },
  { value: 'viewings_scheduled', label: 'Viewings Scheduled' },
  { value: 'offer_made', label: 'Offer Made' },
  { value: 'negotiation', label: 'Negotiation' },
  { value: 'under_contract', label: 'Under Contract' },
  { value: 'commission_paid', label: 'Commission Paid' },
]

export function LeadsPage() {
  const { t } = useTranslation()
  const [allLeads, setAllLeads] = useState<Tenant[]>([])
  const [isLoading, setIsLoading] = useState(true)
  const [searchTerm, setSearchTerm] = useState('')
  const [showAddModal, setShowAddModal] = useState(false)
  const [editingId, setEditingId] = useState<string | null>(null)
  const [menuOpenId, setMenuOpenId] = useState<string | null>(null)
  const [expandedId, setExpandedId] = useState<string | null>(null)
  const hasLoaded = useRef(false)

  // Filter states
  const [filterBhk, setFilterBhk] = useState('')
  const [filterFurnishing, setFilterFurnishing] = useState('')
  const [filterTenantType, setFilterTenantType] = useState('')
  const [filterStatus, setFilterStatus] = useState('')
  const [filterBudgetMin, setFilterBudgetMin] = useState('')
  const [filterBudgetMax, setFilterBudgetMax] = useState('')
  const [showFilters, setShowFilters] = useState(false)
  const [dealClosureId, setDealClosureId] = useState<string | null>(null)
  const [selectedIds, setSelectedIds] = useState<string[]>([])
  const [isDeleting, setIsDeleting] = useState(false)
  const [viewMode, setViewMode] = useState<'list' | 'kanban'>('kanban')
  const [draggedLeadId, setDraggedLeadId] = useState<string | null>(null)

  useEffect(() => {
    // Enable HTML5 drag-and-drop on mobile devices
    polyfill({
      forceApply: false,
      holdToDrag: 200, // Important for allowing native scroll when just swiping
    })

    // Create a listener to prevent pull-to-refresh or accidental scrolling only while dragging
    const preventScroll = (e: TouchEvent) => {
      // If we are actively dragging, disable document scroll
      if (document.documentElement.classList.contains('mobile-drag-drop-active')) {
        e.preventDefault()
      }
    }

    // Passive false is required to be able to call e.preventDefault()
    window.addEventListener('touchmove', preventScroll, { passive: false })

    if (hasLoaded.current) {
      return () => window.removeEventListener('touchmove', preventScroll)
    }

    hasLoaded.current = true
    loadLeads()

    return () => window.removeEventListener('touchmove', preventScroll)
  }, [])

  const handleStatusChange = async (leadId: string, newStatus: string) => {
    try {
      const updated = await updateTenant(leadId, {
        status: newStatus,
        updated_at: new Date().toISOString()
      })
      setAllLeads(prev => prev.map(l => l.id === leadId ? updated : l))
      toast.success('Status updated', {
        duration: 2000,
        style: { background: '#10b981', color: '#fff' },
      })
    } catch (error) {
      toast.error('Failed to update status')
    }
  }

  const loadLeads = async () => {
    try {
      setIsLoading(true)
      const leads = await getTenants()
      setAllLeads(leads)
    } catch (error) {
      toast.error('Failed to load leads')
    } finally {
      setIsLoading(false)
    }
  }

  const handleDelete = async (id: string) => {
    if (!confirm(t('common.confirm_delete'))) return
    try {
      await deleteTenant(id)
      setAllLeads(allLeads.filter(l => l.id !== id))
      toast.success(t('common.success'), {
        duration: 4000,
        icon: <Trash2 size={20} />,
        style: { background: '#10b981', color: '#fff' },
      })
      setMenuOpenId(null)
      if (expandedId === id) setExpandedId(null)
    } catch (error: any) {
      const errorMsg = getFriendlyError(error, 'Failed to delete lead')
      toast.error(errorMsg, {
        duration: 5000,
        style: { background: '#ef4444', color: '#fff' },
      })
    }
  }

  const handleBulkDelete = async () => {
    if (selectedIds.length === 0) return
    if (!confirm(t('common.confirm_delete'))) return

    setIsDeleting(true)
    try {
      // Delete all selected leads
      await Promise.all(selectedIds.map(id => deleteTenant(id)))
      setAllLeads(allLeads.filter(l => !selectedIds.includes(l.id)))
      toast.success(t('common.success'), {
        duration: 4000,
        icon: <Trash2 size={20} />,
        style: { background: '#10b981', color: '#fff' },
      })
      setSelectedIds([])
    } catch (error: any) {
      const errorMsg = getFriendlyError(error, 'Failed to delete leads')
      toast.error(errorMsg, {
        duration: 5000,
        style: { background: '#ef4444', color: '#fff' },
      })
    } finally {
      setIsDeleting(false)
    }
  }

  const toggleSelection = (id: string) => {
    setSelectedIds(prev =>
      prev.includes(id) ? prev.filter(i => i !== id) : [...prev, id]
    )
  }

  const toggleSelectAll = () => {
    if (selectedIds.length === filteredLeads.length) {
      setSelectedIds([])
    } else {
      setSelectedIds(filteredLeads.map(l => l.id))
    }
  }

  const handleExpand = (leadId: string) => {
    if (expandedId === leadId) {
      setExpandedId(null)
    } else {
      setExpandedId(leadId)
    }
  }

  // Reset all filters
  const resetFilters = () => {
    setSearchTerm('')
    setFilterBhk('')
    setFilterFurnishing('')
    setFilterTenantType('')
    setFilterStatus('')
    setFilterBudgetMin('')
    setFilterBudgetMax('')
  }

  // Check if any filter is active
  const hasActiveFilters = searchTerm || filterBhk || filterFurnishing || filterTenantType || filterStatus || filterBudgetMin || filterBudgetMax

  // Comprehensive filter logic
  const filteredLeads = allLeads
    .filter(lead => {
      // Text search - search across S.NO, name, phone, locations, occupation
      if (searchTerm) {
        const search = searchTerm.toLowerCase()
        // Check if search is numeric (for S.NO search)
        const isNumeric = /^\d+$/.test(searchTerm.trim())
        const matchesText =
          (isNumeric && (lead as any).s_no?.toString() === searchTerm.trim()) ||  // Exact S.NO match
          lead.name?.toLowerCase().includes(search) ||
          lead.phone?.toLowerCase().includes(search) ||
          lead.occupation?.toLowerCase().includes(search) ||
          lead.preferred_locations?.some(loc => loc.toLowerCase().includes(search)) ||
          `${lead.bhk_type} bhk`.includes(search) ||
          `${lead.bhk_type}bhk`.includes(search)

        if (!matchesText) return false
      }

      // BHK filter
      if (filterBhk && lead.bhk_type !== parseInt(filterBhk)) return false

      // Furnishing filter
      if (filterFurnishing && lead.furnishing_type !== filterFurnishing) return false

      // Tenant type filter
      if (filterTenantType && lead.tenant_type !== filterTenantType) return false

      // Status filter
      if (filterStatus) {
        const leadStatus = lead.status || 'active'
        if (leadStatus !== filterStatus) return false
      }

      // Budget min filter
      if (filterBudgetMin) {
        const minBudget = parseInt(filterBudgetMin)
        if (lead.budget_max < minBudget) return false
      }

      // Budget max filter
      if (filterBudgetMax) {
        const maxBudget = parseInt(filterBudgetMax)
        if (lead.budget_min > maxBudget) return false
      }

      return true
    })
    .sort((a, b) => {
      // Sort: not closed first, closed last
      const aStatus = (a as any).deal_status || 'searching'
      const bStatus = (b as any).deal_status || 'searching'

      // If both are closed or both are not closed, sort by date (newest first)
      if ((aStatus === 'closed' && bStatus === 'closed') ||
        (aStatus !== 'closed' && bStatus !== 'closed')) {
        const aDate = (a as any).deal_closed_date ? new Date((a as any).deal_closed_date).getTime() : 0
        const bDate = (b as any).deal_closed_date ? new Date((b as any).deal_closed_date).getTime() : 0
        return bDate - aDate // Most recent first
      }

      // Not closed comes before closed
      if (aStatus !== 'closed' && bStatus === 'closed') return -1
      if (aStatus === 'closed' && bStatus !== 'closed') return 1
      return 0
    })

  const formatCurrency = (value: number) => {
    if (value >= 100000) return `₹${(value / 100000).toFixed(1)}L`
    if (value >= 1000) return `₹${(value / 1000).toFixed(0)}K`
    return `₹${value}`
  }

  const formatDate = (date: string | null) => {
    if (!date) return 'Flexible'
    return new Date(date).toLocaleDateString('en-IN', { day: 'numeric', month: 'short' })
  }

  const getScoreColor = (score: number) => {
    if (score >= 70) return 'bg-emerald-100 text-emerald-700 border-emerald-200'
    if (score >= 50) return 'bg-amber-100 text-amber-700 border-amber-200'
    return 'bg-red-100 text-red-700 border-red-200'
  }

  return (
    <AppLayout title="Leads">
      <div className="p-4 sm:p-6 lg:p-8 bg-slate-100 min-h-full">
        {/* Page Header */}
        <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 mb-6">
          <div>
            <h1 className="text-2xl sm:text-3xl font-bold text-slate-900">Leads</h1>
            <p className="text-sm text-slate-500 mt-1">Manage and track all your tenant leads</p>
          </div>
          <div className="flex items-center gap-3">
            <div className="bg-white rounded-lg p-1 border border-slate-200 flex items-center">
              <button
                onClick={() => setViewMode('list')}
                className={`p-2 rounded-md transition-colors ${viewMode === 'list' ? 'bg-indigo-50 text-indigo-600' : 'text-slate-500 hover:bg-slate-50'}`}
                title="List View"
              >
                <List className="w-5 h-5" />
              </button>
              <button
                onClick={() => setViewMode('kanban')}
                className={`p-2 rounded-md transition-colors ${viewMode === 'kanban' ? 'bg-indigo-50 text-indigo-600' : 'text-slate-500 hover:bg-slate-50'}`}
                title="Board View"
              >
                <LayoutGrid className="w-5 h-5" />
              </button>
            </div>
            <Button
              onClick={() => setShowAddModal(true)}
              className="gap-2 w-full sm:w-auto bg-indigo-600 hover:bg-indigo-700 text-white rounded-lg h-11"
            >
              <Plus className="w-4 h-4" />
              {t('leads.add_new')}
            </Button>
          </div>
        </div>

        {/* Recent Leads Card */}
        <div className="bg-white rounded-2xl border border-slate-200 overflow-hidden">
          {/* Card Header with Search and Filters */}
          <div className="p-4 sm:p-6 border-b border-slate-100">
            <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 mb-4">
              <div className="flex items-center gap-3">
                {filteredLeads.length > 0 && (
                  <div className="flex items-center">
                    <input
                      type="checkbox"
                      checked={selectedIds.length === filteredLeads.length && filteredLeads.length > 0}
                      onChange={toggleSelectAll}
                      className="w-4 h-4 text-indigo-600 border-slate-300 rounded focus:ring-indigo-500 cursor-pointer"
                    />
                  </div>
                )}
                <div>
                  <h2 className="text-lg font-bold text-slate-900">{t('leads.title')}</h2>
                  {selectedIds.length > 0 && (
                    <p className="text-sm text-indigo-600 font-medium">{t('leads.items_selected', { count: selectedIds.length })}</p>
                  )}
                </div>
              </div>
              <div className="flex gap-2">
                {/* Search */}
                <div className="relative flex-1 sm:flex-initial">
                  <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-slate-400" />
                  <Input
                    placeholder={t('leads.search_placeholder')}
                    value={searchTerm}
                    onChange={(e) => setSearchTerm(e.target.value)}
                    className="pl-10 h-10 w-full sm:w-72 bg-slate-50 border-slate-200"
                  />
                </div>
                <Button
                  variant="outline"
                  onClick={() => setShowFilters(!showFilters)}
                  className={`h-10 gap-2 ${showFilters ? 'bg-indigo-50 border-indigo-200 text-indigo-700' : ''}`}
                >
                  <svg className="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M3 4a1 1 0 011-1h16a1 1 0 011 1v2.586a1 1 0 01-.293.707l-6.414 6.414a1 1 0 00-.293.707V17l-4 4v-6.586a1 1 0 00-.293-.707L3.293 7.293A1 1 0 013 6.586V4z" />
                  </svg>
                  {t('properties.filters')}
                  {hasActiveFilters && <span className="w-2 h-2 bg-indigo-500 rounded-full" />}
                </Button>
              </div>
            </div>

            {/* Filter Dropdowns */}
            {showFilters && (
              <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-3 pt-4 border-t border-slate-100">
                <CustomSelectStandard
                  value={filterBhk}
                  onChange={setFilterBhk}
                  options={bhkFilterOptions}
                  placeholder="All BHK"
                />
                <CustomSelectStandard
                  value={filterFurnishing}
                  onChange={setFilterFurnishing}
                  options={furnishingFilterOptions}
                  placeholder="All Furnishing"
                />
                <CustomSelectStandard
                  value={filterTenantType}
                  onChange={setFilterTenantType}
                  options={tenantTypeFilterOptions}
                  placeholder="All Types"
                />
                <CustomSelectStandard
                  value={filterStatus}
                  onChange={setFilterStatus}
                  options={statusFilterOptions}
                  placeholder="All Status"
                />
                <Input
                  type="number"
                  placeholder="Min Budget"
                  value={filterBudgetMin}
                  onChange={(e) => setFilterBudgetMin(e.target.value)}
                  className="h-10 bg-slate-50 border-slate-200"
                />
                <Input
                  type="number"
                  placeholder="Max Budget"
                  value={filterBudgetMax}
                  onChange={(e) => setFilterBudgetMax(e.target.value)}
                  className="h-10 bg-slate-50 border-slate-200"
                />
                {hasActiveFilters && (
                  <Button variant="ghost" onClick={resetFilters} className="h-10 text-slate-500 hover:text-slate-700">
                    <X className="w-4 h-4 mr-1" /> {t('properties.filters')}
                  </Button>
                )}
              </div>
            )}
          </div>

          {/* Stats Row */}
          <div className="flex gap-4 p-4 sm:px-6 border-b border-slate-100 overflow-x-auto">
            <div className="flex items-center gap-2 text-sm">
              <span className="text-slate-500">Total:</span>
              <span className="font-bold text-slate-900">{allLeads.length}</span>
            </div>
            <div className="flex items-center gap-2 text-sm">
              <span className="w-2 h-2 rounded-full bg-indigo-500"></span>
              <span className="text-slate-500">Active:</span>
              <span className="font-bold text-indigo-600">{allLeads.filter(l => !l.status || l.status === 'active').length}</span>
            </div>
            <div className="flex items-center gap-2 text-sm">
              <span className="w-2 h-2 rounded-full bg-amber-500"></span>
              <span className="text-slate-500">Moving Soon:</span>
              <span className="font-bold text-amber-600">
                {allLeads.filter(l => l.move_in_date && new Date(l.move_in_date) <= new Date(Date.now() + 30 * 24 * 60 * 60 * 1000)).length}
              </span>
            </div>
          </div>

          {/* View Mode Wrapper */}
          {viewMode === 'kanban' ? (
            <div className="p-4 sm:p-6 pb-2 overflow-x-auto min-h-[500px] snap-x snap-mandatory hide-scrollbar">
              <div className="flex gap-4 sm:gap-6 h-[calc(100vh-320px)] min-h-[400px] pb-4">
                {KANBAN_STAGES.map(stage => {
                  const stageLeads = filteredLeads.filter(l => normalizeStatus(l.status) === stage.id)
                  return (
                    <div
                      key={stage.id}
                      data-stage-id={stage.id}
                      className="w-[280px] sm:w-[320px] flex-shrink-0 flex flex-col bg-slate-100/50 rounded-xl transition-colors border border-slate-200 shadow-sm snap-center select-none"
                      onDragOver={(e) => { e.preventDefault(); e.currentTarget.classList.add('bg-indigo-50', 'border-indigo-300') }}
                      onDragLeave={(e) => { e.currentTarget.classList.remove('bg-indigo-50', 'border-indigo-300') }}
                      onDrop={(e) => {
                        e.preventDefault();
                        e.currentTarget.classList.remove('bg-indigo-50', 'border-indigo-300');
                        if (draggedLeadId) {
                          handleStatusChange(draggedLeadId, stage.id)
                          setDraggedLeadId(null)
                        }
                      }}
                      // Touch support for drop zones
                      onTouchEnd={(e) => {
                        e.currentTarget.classList.remove('bg-indigo-50', 'border-indigo-300');
                        if (draggedLeadId) {
                          handleStatusChange(draggedLeadId, stage.id)
                          setDraggedLeadId(null)
                        }
                      }}
                    >
                      {/* Stage Header */}
                      <div className="p-3 font-semibold text-sm flex items-center justify-between border-b border-slate-200 bg-slate-50/50 rounded-t-xl">
                        <div className="flex items-center gap-2">
                          <div className={`w-2 h-2 rounded-full ${stage.dot}`} />
                          <span className="text-slate-700">{stage.label}</span>
                        </div>
                        <span className="bg-white px-2 py-0.5 rounded-full text-xs text-slate-500 border border-slate-200 shadow-sm font-medium">
                          {stageLeads.length}
                        </span>
                      </div>
                      {/* Stage Cards */}
                      <div className="flex-1 overflow-y-auto p-3 space-y-3 custom-scrollbar">
                        {stageLeads.map(lead => {
                          const daysSinceUpdate = lead.updated_at ? (new Date().getTime() - new Date(lead.updated_at).getTime()) / (1000 * 3600 * 24) : 0
                          const showStagnation = daysSinceUpdate > 3
                          return (
                            <div
                              key={lead.id}
                              draggable
                              onDragStart={(e) => {
                                setDraggedLeadId(lead.id)
                                // Only set for non-touch
                                if (e.dataTransfer) {
                                  e.dataTransfer.setData('text/plain', lead.id)
                                  e.dataTransfer.effectAllowed = 'move'
                                }
                              }}
                              onDragEnd={() => setDraggedLeadId(null)}
                              onClick={() => setEditingId(lead.id)}
                              className="bg-white p-4 rounded-xl shadow-sm border border-slate-200 cursor-grab active:cursor-grabbing hover:border-indigo-400 hover:shadow-md transition-all group relative"
                            >
                              <div className="flex justify-between items-start mb-2">
                                <div className="font-bold text-slate-900 text-sm truncate pr-2 group-hover:text-indigo-700 transition-colors">{lead.name}</div>
                                {showStagnation && (
                                  <div title={`No updates in ${Math.round(daysSinceUpdate)} days`} className="text-red-500 bg-red-50 p-1.5 rounded-full flex-shrink-0 border border-red-100 shadow-sm relative -top-1">
                                    <AlertCircle className="w-3.5 h-3.5" />
                                  </div>
                                )}
                              </div>
                              <div className="text-xs text-slate-500 mb-3 truncate font-medium">{lead.occupation || 'No occupation'}</div>
                              <div className="flex flex-wrap gap-2 text-xs font-semibold">
                                <span className="bg-slate-100/80 text-slate-600 px-2.5 py-1 rounded-md border border-slate-200">{lead.bhk_type} BHK</span>
                                <span className="bg-emerald-50 text-emerald-700 px-2.5 py-1 rounded-md border border-emerald-100">{formatCurrency(lead.budget_max)} Max</span>
                              </div>
                              <div className="flex items-center justify-between mt-3 pt-3 border-t border-slate-100">
                                <div className="flex items-center text-[10px] text-slate-400 gap-1 font-medium">
                                  <Clock className="w-3 h-3" />
                                  {showStagnation ? <span className="text-red-500 font-semibold">{Math.round(daysSinceUpdate)}d ago</span> : `${Math.round(daysSinceUpdate)}d ago`}
                                </div>
                                <button
                                  onClick={(e) => { e.stopPropagation(); setMenuOpenId(menuOpenId === lead.id ? null : lead.id) }}
                                  className="text-slate-400 hover:text-indigo-600 p-1.5 rounded-md hover:bg-slate-100 transition-colors"
                                >
                                  <MoreHorizontal className="w-4 h-4" />
                                </button>
                              </div>

                              {/* Mini Actions Menu inside Kanban Card */}
                              {menuOpenId === lead.id && (
                                <div className="absolute right-2 bottom-12 w-48 bg-white border border-slate-200 rounded-xl shadow-xl z-50 overflow-hidden flex flex-col">
                                  <div className="px-4 py-2 border-b border-slate-100 bg-slate-50" onClick={(e) => e.stopPropagation()}>
                                    <label className="text-[10px] font-semibold text-slate-500 uppercase tracking-wider mb-1 block">Move to Stage</label>
                                    <select
                                      className="w-full text-sm border border-slate-200 rounded-md py-1.5 px-2 bg-white text-slate-700 focus:outline-none focus:border-indigo-500"
                                      value={normalizeStatus(lead.status)}
                                      onChange={(e) => {
                                        e.stopPropagation();
                                        handleStatusChange(lead.id, e.target.value);
                                        setMenuOpenId(null);
                                      }}
                                    >
                                      {KANBAN_STAGES.map(s => (
                                        <option key={s.id} value={s.id}>{s.label}</option>
                                      ))}
                                    </select>
                                  </div>
                                  <button
                                    onClick={(e) => { e.stopPropagation(); setDealClosureId(lead.id); setMenuOpenId(null) }}
                                    className="w-full text-left px-4 py-2.5 text-sm text-indigo-600 hover:bg-indigo-50 font-medium border-b border-slate-100 flex items-center gap-2"
                                  >
                                    <CheckCircle2 className="w-4 h-4" /> Mark Deal
                                  </button>
                                  <button
                                    onClick={(e) => { e.stopPropagation(); handleDelete(lead.id); setMenuOpenId(null) }}
                                    className="w-full text-left px-4 py-2.5 text-sm text-red-600 hover:bg-red-50 font-medium flex items-center gap-2"
                                  >
                                    <Trash2 className="w-4 h-4" /> Delete
                                  </button>
                                </div>
                              )}
                            </div>
                          )
                        })}
                      </div>
                    </div>
                  )
                })}
              </div>
            </div>
          ) : (
            <div className="p-4 sm:p-6">
              {/* Lead List */}
              {isLoading ? (
                <div className="flex items-center justify-center py-16">
                  <Loader2 className="w-8 h-8 animate-spin text-indigo-600" />
                </div>
              ) : filteredLeads.length > 0 ? (
                <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
                  {filteredLeads.map((lead) => {
                    const isExpanded = expandedId === lead.id

                    return (
                      <div
                        key={lead.id}
                        className={`bg-white rounded-xl border border-slate-200 hover:shadow-lg hover:border-slate-300 transition-all ${isExpanded ? 'ring-2 ring-indigo-500' : ''}`}
                      >
                        {/* Card Header */}
                        <div className="p-4 border-b border-slate-100">
                          <div className="flex items-start justify-between">
                            <div className="flex items-start gap-3">
                              <div className="flex items-center pt-1">
                                <input
                                  type="checkbox"
                                  checked={selectedIds.includes(lead.id)}
                                  onChange={() => toggleSelection(lead.id)}
                                  onClick={(e) => e.stopPropagation()}
                                  className="w-4 h-4 text-indigo-600 border-slate-300 rounded focus:ring-indigo-500 cursor-pointer"
                                />
                              </div>
                              <div className="w-10 h-10 bg-indigo-500 rounded-xl flex items-center justify-center text-white font-bold">
                                {lead.name?.charAt(0).toUpperCase() || 'T'}
                              </div>
                              <div className="min-w-0 flex-1">
                                <div className="flex items-center gap-2 mb-1">
                                  <span className="text-xs text-slate-400 font-medium">S.NO: {(lead as any).s_no ?? '-'}</span>
                                </div>
                                <h3 className="font-bold text-slate-900 truncate">{lead.name}</h3>
                                <p className="text-sm text-slate-500 truncate">{lead.occupation || 'Not specified'}</p>
                              </div>
                            </div>

                            {/* Menu */}
                            <div className="relative">
                              <button
                                onClick={() => setMenuOpenId(menuOpenId === lead.id ? null : lead.id)}
                                className="p-2 hover:bg-slate-100 rounded-lg transition-colors"
                              >
                                <MoreHorizontal className="w-4 h-4 text-slate-400" />
                              </button>

                              {menuOpenId === lead.id && (
                                <>
                                  <div className="fixed inset-0 z-40" onClick={() => setMenuOpenId(null)} />
                                  <div className="absolute right-0 mt-1 w-40 bg-white border border-slate-200 rounded-xl shadow-xl z-50 overflow-hidden">
                                    <button
                                      onClick={() => { setEditingId(lead.id); setMenuOpenId(null) }}
                                      className="w-full text-left px-4 py-3 text-sm text-slate-700 hover:bg-slate-50 flex items-center gap-2"
                                    >
                                      <Pencil className="w-4 h-4" /> {t('common.edit')}
                                    </button>
                                    <button
                                      onClick={() => { setDealClosureId(lead.id); setMenuOpenId(null) }}
                                      className="w-full text-left px-4 py-3 text-sm text-indigo-600 hover:bg-indigo-50 flex items-center gap-2"
                                    >
                                      <CheckCircle2 className="w-4 h-4" /> Mark Deal
                                    </button>
                                    <div className="border-t border-slate-100" />
                                    <button
                                      onClick={() => { handleDelete(lead.id); setMenuOpenId(null) }}
                                      className="w-full text-left px-4 py-3 text-sm font-medium text-red-600 hover:bg-red-50 flex items-center gap-2 transition-colors"
                                    >
                                      <Trash2 className="w-4 h-4" /> {t('common.delete')}
                                    </button>
                                  </div>
                                </>
                              )}
                            </div>
                          </div>
                        </div>

                        {/* Card Body */}
                        <div className="p-4 space-y-3">
                          {lead.phone && (
                            <div className="flex items-center gap-2 text-sm text-slate-600">
                              <Smartphone className="w-4 h-4 text-slate-400 flex-shrink-0" />
                              <a href={`tel:${lead.phone}`} className="hover:text-indigo-600 truncate">{lead.phone}</a>
                            </div>
                          )}


                          <div className="grid grid-cols-2 gap-3 pt-2">
                            <div className="bg-slate-50 rounded-lg p-2.5">
                              <p className="text-xs text-slate-500">{t('leads.type')}</p>
                              <p className="text-sm font-bold text-slate-900">{lead.bhk_type} BHK</p>
                            </div>
                            <div className="bg-slate-50 rounded-lg p-2.5">
                              <p className="text-xs text-slate-500">{t('leads.budget')}</p>
                              <p className="text-sm font-bold text-slate-900">
                                {formatCurrency(lead.budget_min)} - {formatCurrency(lead.budget_max)}
                              </p>
                            </div>
                          </div>

                          <div className="flex flex-wrap gap-2">
                            {lead.move_in_date && (
                              <span className="px-2 py-1 bg-amber-50 text-amber-700 text-xs rounded-full flex items-center gap-1">
                                <CalendarDays className="w-3 h-3" />{formatDate(lead.move_in_date)}
                              </span>
                            )}
                            {lead.pet_friendly && (
                              <span className="px-2 py-1 bg-green-50 text-green-700 text-xs rounded-full">🐾 Pet-friendly</span>
                            )}
                            {lead.tenant_type && (
                              <span className="px-2 py-1 bg-purple-50 text-purple-700 text-xs rounded-full capitalize">{lead.tenant_type}</span>
                            )}
                          </div>
                        </div>

                        {/* Expandable Matches Section */}
                        {isExpanded && (
                          <div className="border-t border-slate-200 bg-slate-50">
                            <div className="p-4">
                              <div className="flex items-center gap-2 mb-3">
                                <Building className="w-4 h-4 text-indigo-600" />
                                <h4 className="font-semibold text-slate-900 text-sm">{t('leads.matching_properties')}</h4>
                              </div>
                              <MatchList type="tenant" parentId={lead.id} />
                            </div>
                          </div>
                        )}

                        {/* Card Footer */}
                        <div className="px-4 py-3 bg-slate-50 border-t border-slate-100 flex items-center justify-between">
                          <div className="flex items-center gap-2">
                            <span className={`px-3 py-1 rounded-full text-xs font-medium ${!lead.status || lead.status === 'active'
                              ? 'bg-emerald-100 text-emerald-700'
                              : 'bg-slate-200 text-slate-600'
                              }`}>
                              {lead.status || t('common.active')}
                            </span>
                            {(lead as any).deal_status && (lead as any).deal_status !== 'searching' && (
                              <span className={`px-3 py-1 rounded-full text-xs font-medium flex items-center gap-1 ${(lead as any).deal_status === 'closed'
                                ? 'bg-blue-100 text-blue-700'
                                : 'bg-amber-100 text-amber-700'
                                }`}>
                                {(lead as any).deal_status === 'closed' ? (
                                  <><CheckCircle2 className="w-3 h-3" /> Closed</>
                                ) : (
                                  <><XCircle className="w-3 h-3" /> {t('common.not_closed')}</>
                                )}
                              </span>
                            )}
                          </div>
                          <button
                            onClick={() => handleExpand(lead.id)}
                            className="text-sm text-indigo-600 font-medium hover:text-indigo-700 flex items-center gap-1"
                          >
                            {isExpanded ? (
                              <>{t('properties.collapse')} <ChevronUp className="w-4 h-4" /></>
                            ) : (
                              <>{t('properties.view_matches')} <ChevronDown className="w-4 h-4" /></>
                            )}
                          </button>
                        </div>
                      </div>
                    )
                  })}
                </div>
              ) : (
                <div className="text-center py-16">
                  <Users className="w-16 h-16 text-slate-200 mx-auto mb-4" />
                  <h3 className="text-lg font-bold text-slate-900 mb-2">
                    {searchTerm ? t('leads.no_results') : t('leads.no_leads')}
                  </h3>
                  <p className="text-sm text-slate-500 mb-6">
                    {searchTerm ? t('properties.try_different') : t('leads.add_first')}
                  </p>
                  {!searchTerm && (
                    <Button onClick={() => setShowAddModal(true)} className="gap-2 bg-indigo-600 hover:bg-indigo-700">
                      <Plus className="w-4 h-4" /> {t('leads.add_new')}
                    </Button>
                  )}
                </div>
              )}
            </div>
          )}
        </div>
      </div>

      {/* Floating Bulk Delete Button */}
      {
        selectedIds.length > 0 && (
          <div className="fixed bottom-8 left-1/2 transform -translate-x-1/2 z-40 animate-in slide-in-from-bottom">
            <div className="bg-white rounded-full shadow-2xl border-2 border-red-200 px-6 py-3 flex items-center gap-4">
              <span className="text-sm font-semibold text-slate-700">
                {t('leads.items_selected', { count: selectedIds.length })}
              </span>
              <div className="h-6 w-px bg-slate-200" />
              <Button
                onClick={handleBulkDelete}
                disabled={isDeleting}
                className="bg-red-600 hover:bg-red-700 text-white gap-2 h-9 rounded-full shadow-lg"
              >
                {isDeleting ? (
                  <>
                    <Loader2 className="w-4 h-4 animate-spin" />
                    <span>{t('properties.deleting')}</span>
                  </>
                ) : (
                  <>
                    <Trash2 className="w-4 h-4" />
                    <span>{t('properties.delete_selected')}</span>
                  </>
                )}
              </Button>
              <button
                onClick={() => setSelectedIds([])}
                className="text-slate-400 hover:text-slate-600 p-1"
              >
                <X className="w-4 h-4" />
              </button>
            </div>
          </div>
        )
      }

      {/* Add Lead Modal */}
      {
        showAddModal && (
          <LeadModal
            onClose={() => setShowAddModal(false)}
            onSave={async (data) => {
              try {
                const created = await createTenant(data)
                setAllLeads([created, ...allLeads])
                setShowAddModal(false)
                toast.success('Tenant added successfully!', {
                  duration: 4000,
                  icon: '👤',
                  style: { background: '#10b981', color: '#fff' },
                })
                // Calculate matches for the new lead in the background
                calculateMatches().catch(() => { })
              } catch (error: any) {
                const errorMsg = getFriendlyError(error, 'Failed to add tenant')
                toast.error(errorMsg, {
                  duration: 5000,
                  style: { background: '#ef4444', color: '#fff' },
                })
              }
            }}
          />
        )
      }

      {/* Edit Lead Modal */}
      {
        editingId && (
          <LeadModal
            lead={allLeads.find(l => l.id === editingId)}
            onClose={() => setEditingId(null)}
            onSave={async (data) => {
              try {
                const updated = await updateTenant(editingId, data)
                setAllLeads(allLeads.map(l => l.id === editingId ? updated : l))
                setEditingId(null)
                toast.success('Tenant updated successfully!', {
                  duration: 4000,
                  icon: '✅',
                  style: { background: '#10b981', color: '#fff' },
                })
                // Recalculate matches after update
                calculateMatches().catch(() => { })
              } catch (error: any) {
                const errorMsg = getFriendlyError(error, 'Failed to update tenant')
                toast.error(errorMsg, {
                  duration: 5000,
                  style: { background: '#ef4444', color: '#fff' },
                })
              }
            }}
          />
        )
      }

      {/* Deal Closure Modal */}
      {
        dealClosureId && (
          <DealClosureModal
            item={allLeads.find(l => l.id === dealClosureId)!}
            itemType="tenant"
            onClose={() => {
              setDealClosureId(null)
              loadLeads()
            }}
            onSuccess={() => {
              // Do nothing here, wait for the user to close the modal or click 'Generate Invoice'
            }}
          />
        )
      }
    </AppLayout >
  )
}

// Lead Modal Component
function LeadModal({ lead, onClose, onSave }: {
  lead?: Tenant
  onClose: () => void
  onSave: (data: any) => Promise<void>
}) {
  const [isSubmitting, setIsSubmitting] = useState(false)
  const [formData, setFormData] = useState({
    name: lead?.name || '',
    phone: lead?.phone || '',
    occupation: lead?.occupation || '',
    bhk_type: lead?.bhk_type || 2,
    budget_min: lead?.budget_min || 0,
    budget_max: lead?.budget_max || 0,
    sft_min: lead?.sft_min || 0,
    facing: lead?.facing || '',
    move_in_date: lead?.move_in_date || '',
    pet_friendly: lead?.pet_friendly || false,
    tenant_type: lead?.tenant_type || '',
    status: lead?.status || 'active',
    preferred_locations: lead?.preferred_locations?.join(', ') || '',
    furnishing_type: lead?.furnishing_type || 'Any',
    family_size: (lead as any)?.family_size?.toString() || '',    // Direct column
    preferred_floor: (lead as any)?.preferred_floor || (lead?.metadata as any)?.preferred_floor || '',  // Floor preference
    agent: (lead as any)?.agent || '',                            // Agent column
    notes: (lead as any)?.notes || '',                            // Direct column
  })

  // Helper function to normalize phone numbers (remove spaces, dashes, etc.)
  const normalizePhone = (phone: string | null | undefined): string | null => {
    if (!phone) return null
    // Remove all spaces, dashes, parentheses, and other formatting
    const cleaned = phone.replace(/[\s\-()]/g, '')
    // Return null if empty after cleaning, otherwise return cleaned
    return cleaned.length > 0 ? cleaned : null
  }

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()
    setIsSubmitting(true)

    // Parse preferred locations from comma-separated string to array
    const locationsArray = formData.preferred_locations
      .split(',')
      .map(loc => loc.trim())
      .filter(loc => loc.length > 0)

    // Build the data to send - map to actual table columns
    const dataToSend = {
      name: formData.name,
      phone: normalizePhone(formData.phone),  // Normalize phone: remove spaces, dashes
      occupation: formData.occupation,
      bhk_type: formData.bhk_type,
      budget_min: formData.budget_min,
      budget_max: formData.budget_max,
      sft_min: formData.sft_min,
      facing: formData.facing,
      move_in_date: formData.move_in_date || null,
      pet_friendly: formData.pet_friendly,
      tenant_type: formData.tenant_type,
      status: formData.status,
      preferred_locations: locationsArray.length > 0 ? locationsArray : null,
      furnishing_type: formData.furnishing_type,
      family_size: formData.family_size ? parseInt(formData.family_size) : null,  // Direct column
      preferred_floor: formData.preferred_floor || null,                           // Floor preference
      agent: formData.agent || null,                                               // Agent column
      notes: formData.notes || null,                                               // Direct column
    }

    await onSave(dataToSend)
    setIsSubmitting(false)
  }

  const bhkOptions = [
    { value: '1', label: '1 BHK' },
    { value: '2', label: '2 BHK' },
    { value: '3', label: '3 BHK' },
    { value: '4', label: '4 BHK' },
    { value: '5', label: '5 BHK' },
  ]

  const tenantTypeOptions = [
    { value: '', label: 'Select Type' },
    { value: 'family', label: 'Family' },
    { value: 'bachelors', label: 'Bachelors' },
  ]

  // Facing options - show full names, send short codes
  const facingOptions = [
    { value: '', label: 'Any Direction' },
    { value: 'N', label: 'North' },
    { value: 'S', label: 'South' },
    { value: 'E', label: 'East' },
    { value: 'W', label: 'West' },
    { value: 'NE', label: 'North-East' },
    { value: 'NW', label: 'North-West' },
    { value: 'SE', label: 'South-East' },
    { value: 'SW', label: 'South-West' },
  ]

  // Furnishing options - show full names, send short codes
  const furnishingOptions = [
    { value: '', label: 'Any' },
    { value: 'fully', label: 'Fully Furnished' },
    { value: 'semi', label: 'Semi Furnished' },
    { value: 'unfurnished', label: 'Unfurnished' },
  ]

  const statusOptions = [
    { value: 'active', label: 'Active' },
    { value: 'new', label: 'New' },
    { value: 'contacted', label: 'Contacted' },
    { value: 'converted', label: 'Converted' },
  ]

  // Family/Bachelor size options
  const familySizeOptions = [
    { value: '', label: 'Select Size' },
    { value: '1', label: '1 Person' },
    { value: '2', label: '2 People' },
    { value: '3', label: '3 People' },
    { value: '4', label: '4 People' },
    { value: '5', label: '5 People' },
    { value: '6+', label: '6+ People' },
  ]

  // Floor preference options
  const floorPreferenceOptions = [
    { value: '', label: 'Any Floor' },
    { value: 'ground', label: 'Ground Floor' },
    { value: 'low', label: 'Lower Floors (1-2)' },
    { value: 'middle', label: 'Middle Floors (3-10)' },
    { value: 'high', label: 'High Floors (10+)' },
    { value: '1', label: '1st Floor' },
    { value: '2', label: '2nd Floor' },
    { value: '3', label: '3rd Floor' },
    { value: '4', label: '4th Floor' },
    { value: '5', label: '5th Floor' },
    { value: '6', label: '6th Floor' },
    { value: '7', label: '7th Floor' },
    { value: '8', label: '8th Floor' },
    { value: '9', label: '9th Floor' },
    { value: '10', label: '10th Floor' },
  ]

  return (
    <div className="fixed inset-0 z-50 flex items-end sm:items-center justify-center">
      <div className="absolute inset-0 bg-black/50" onClick={onClose} />
      <div className="relative w-full sm:max-w-lg bg-white rounded-t-3xl sm:rounded-2xl max-h-[90vh] overflow-y-auto">
        <div className="sticky top-0 bg-white border-b border-slate-200 px-4 sm:px-6 py-4 flex items-center justify-between z-10">
          <h2 className="text-lg font-bold text-slate-900">{lead ? 'Edit Lead' : 'Add New Lead'}</h2>
          <button onClick={onClose} className="p-2 hover:bg-slate-100 rounded-lg">
            <X className="w-5 h-5 text-slate-500" />
          </button>
        </div>

        <form onSubmit={handleSubmit} className="p-4 sm:p-6 space-y-5">
          {/* Basic Info */}
          <div>
            <label className="block text-sm font-medium text-slate-700 mb-2">Name *</label>
            <Input
              value={formData.name}
              onChange={(e) => setFormData({ ...formData, name: e.target.value })}
              placeholder="Enter tenant name"
              required
              className="h-12 bg-slate-50 border-slate-200"
            />
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Phone</label>
              <Input
                value={formData.phone}
                onChange={(e) => setFormData({ ...formData, phone: e.target.value })}
                placeholder="+91 98765 43210"
                className="h-12 bg-slate-50 border-slate-200"
              />
            </div>

          </div>

          <div>
            <label className="block text-sm font-medium text-slate-700 mb-2">Occupation</label>
            <Input
              value={formData.occupation}
              onChange={(e) => setFormData({ ...formData, occupation: e.target.value })}
              placeholder="e.g., Software Engineer"
              className="h-12 bg-slate-50 border-slate-200"
            />
          </div>

          {/* Property Requirements */}
          <div className="pt-2 border-t border-slate-100">
            <h3 className="text-sm font-semibold text-slate-900 mb-4">Property Requirements</h3>
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">BHK *</label>
              <CustomSelectStandard
                value={String(formData.bhk_type)}
                onChange={(val) => setFormData({ ...formData, bhk_type: parseInt(val) })}
                options={bhkOptions}
                placeholder="Select BHK"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Min Area (sqft)</label>
              <Input
                type="number"
                value={formData.sft_min || ''}
                onChange={(e) => setFormData({ ...formData, sft_min: parseInt(e.target.value) || 0 })}
                placeholder="1000"
                className="h-12 bg-slate-50 border-slate-200"
              />
            </div>
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Min Budget (₹) *</label>
              <Input type="number" value={formData.budget_min || ''} onChange={(e) => setFormData({ ...formData, budget_min: parseInt(e.target.value) || 0 })} placeholder="20000" required className="h-12 bg-slate-50 border-slate-200" />
            </div>
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Max Budget (₹) *</label>
              <Input type="number" value={formData.budget_max || ''} onChange={(e) => setFormData({ ...formData, budget_max: parseInt(e.target.value) || 0 })} placeholder="35000" required className="h-12 bg-slate-50 border-slate-200" />
            </div>
          </div>

          <div>
            <label className="block text-sm font-medium text-slate-700 mb-2">Preferred Locations</label>
            <Input
              value={formData.preferred_locations}
              onChange={(e) => setFormData({ ...formData, preferred_locations: e.target.value })}
              placeholder="e.g., Whitefield, Marathahalli, Sarjapur"
              className="h-12 bg-slate-50 border-slate-200"
            />
            <p className="text-xs text-slate-500 mt-1">Separate multiple locations with commas</p>
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Flat Type</label>
              <CustomSelectStandard
                value={formData.furnishing_type}
                onChange={(val) => setFormData({ ...formData, furnishing_type: val })}
                options={furnishingOptions}
                placeholder="Any"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Facing Pref.</label>
              <CustomSelectStandard
                value={formData.facing}
                onChange={(val) => setFormData({ ...formData, facing: val })}
                options={facingOptions}
                placeholder="Any"
              />
            </div>
          </div>

          <div>
            <label className="block text-sm font-medium text-slate-700 mb-2">Floor Preference</label>
            <CustomSelectStandard
              value={formData.preferred_floor}
              onChange={(val) => setFormData({ ...formData, preferred_floor: val })}
              options={floorPreferenceOptions}
              placeholder="Any Floor"
            />
          </div>

          {/* Tenant Details */}
          <div className="pt-2 border-t border-slate-100">
            <h3 className="text-sm font-semibold text-slate-900 mb-4">Tenant Details</h3>
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Tenant Type</label>
              <CustomSelectStandard
                value={formData.tenant_type}
                onChange={(val) => setFormData({ ...formData, tenant_type: val })}
                options={tenantTypeOptions}
                placeholder="Select"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">
                {formData.tenant_type === 'family' ? 'Family Size' : 'No. of Bachelors'}
              </label>
              <CustomSelectStandard
                value={formData.family_size}
                onChange={(val) => setFormData({ ...formData, family_size: val })}
                options={familySizeOptions}
                placeholder="Select"
              />
            </div>
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Move-in Date</label>
              <Input type="date" value={formData.move_in_date} onChange={(e) => setFormData({ ...formData, move_in_date: e.target.value })} className="h-12 bg-slate-50 border-slate-200" />
            </div>
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Status</label>
              <CustomSelectStandard
                value={formData.status}
                onChange={(val) => setFormData({ ...formData, status: val })}
                options={statusOptions}
                placeholder="Select"
              />
            </div>
          </div>

          <div>
            <label className="block text-sm font-medium text-slate-700 mb-2">Agent</label>
            <Input
              value={formData.agent}
              onChange={(e) => setFormData({ ...formData, agent: e.target.value })}
              placeholder="e.g., Agent Name"
              className="h-12 bg-slate-50 border-slate-200"
            />
          </div>

          <div className="flex items-center justify-between p-4 bg-slate-50 rounded-xl">
            <div>
              <p className="font-medium text-slate-900">Pet Friendly</p>
              <p className="text-sm text-slate-500">Looking for pet-friendly property</p>
            </div>
            <button type="button" onClick={() => setFormData({ ...formData, pet_friendly: !formData.pet_friendly })} className={`w-12 h-7 rounded-full transition-colors ${formData.pet_friendly ? 'bg-emerald-500' : 'bg-slate-300'}`}>
              <div className={`w-5 h-5 bg-white rounded-full shadow transition-transform ${formData.pet_friendly ? 'translate-x-6' : 'translate-x-1'}`} />
            </button>
          </div>

          {/* Notes */}
          <div>
            <label className="block text-sm font-medium text-slate-700 mb-2">Notes</label>
            <textarea
              value={formData.notes}
              onChange={(e) => setFormData({ ...formData, notes: e.target.value })}
              placeholder="Any additional notes about the tenant..."
              rows={3}
              className="w-full px-4 py-3 bg-slate-50 border border-slate-200 rounded-xl text-slate-900 placeholder:text-slate-400 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent resize-none"
            />
          </div>

          <div className="pt-4 pb-safe">
            <Button type="submit" disabled={isSubmitting} className="w-full h-12 text-base bg-indigo-600 hover:bg-indigo-700">
              {isSubmitting ? <Loader2 className="w-5 h-5 animate-spin" /> : <>{lead ? 'Update' : 'Add'} Lead</>}
            </Button>
          </div>
        </form>
      </div>
    </div>
  )
}
