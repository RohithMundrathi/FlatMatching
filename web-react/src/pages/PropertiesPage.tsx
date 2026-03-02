import { useEffect, useRef, useState } from 'react'
import { useLocation, useNavigate } from 'react-router-dom'
import { useTranslation } from 'react-i18next'
import { AppLayout } from '@/components/AppLayout'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { CustomSelectStandard } from '@/components/ui/custom-select'
import { Plus, Search, Loader2, Building, MapPin, MoreHorizontal, Pencil, Trash2, X, ChevronDown, ChevronUp, Users, Star, CheckCircle2, XCircle } from 'lucide-react'
import { getFlats, createFlat, updateFlat, deleteFlat, calculateMatches } from '@/lib/api'
import { MatchList } from '@/components/MatchList'
import type { Flat } from '@/lib/database'
import { DealClosureModal } from '@/components/DealClosureModal'
import toast from 'react-hot-toast'
import { getFriendlyError } from '@/lib/error-utils'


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

const facingFilterOptions = [
  { value: '', label: 'All Facing' },
  { value: 'N', label: 'North' },
  { value: 'S', label: 'South' },
  { value: 'E', label: 'East' },
  { value: 'W', label: 'West' },
  { value: 'NE', label: 'North-East' },
  { value: 'NW', label: 'North-West' },
  { value: 'SE', label: 'South-East' },
  { value: 'SW', label: 'South-West' },
]

const balconyFilterOptions = [
  { value: '', label: 'All Balconies' },
  { value: '0', label: 'No Balcony' },
  { value: '1', label: '1 Balcony' },
  { value: '2', label: '2 Balconies' },
  { value: '3', label: '3+ Balconies' },
]

const availabilityFilterOptions = [
  { value: '', label: 'All' },
  { value: 'true', label: 'Available' },
  { value: 'false', label: 'Occupied' },
]

export function PropertiesPage() {
  const { t } = useTranslation()
  const location = useLocation()
  const navigate = useNavigate()
  const [allFlats, setAllFlats] = useState<Flat[]>([])
  const [isLoading, setIsLoading] = useState(true)
  const [searchTerm, setSearchTerm] = useState('')
  const [showAddModal, setShowAddModal] = useState(false)
  const [editingId, setEditingId] = useState<string | null>(null)
  const [menuOpenId, setMenuOpenId] = useState<string | null>(null)
  const [expandedId, setExpandedId] = useState<string | null>(null)
  const [highlightedId, setHighlightedId] = useState<string | null>(null)
  const hasLoaded = useRef(false)
  const propertyRefs = useRef<Record<string, HTMLDivElement | null>>({})

  // Filter states
  const [filterBhk, setFilterBhk] = useState('')
  const [filterFurnishing, setFilterFurnishing] = useState('')
  const [filterFacing, setFilterFacing] = useState('')
  const [filterBalconies, setFilterBalconies] = useState('')
  const [filterAvailability, setFilterAvailability] = useState('')
  const [filterRentMin, setFilterRentMin] = useState('')
  const [filterRentMax, setFilterRentMax] = useState('')
  const [showFilters, setShowFilters] = useState(false)
  const [dealClosureId, setDealClosureId] = useState<string | null>(null)
  const [selectedIds, setSelectedIds] = useState<string[]>([])
  const [isDeleting, setIsDeleting] = useState(false)

  // Handle highlight parameter from URL
  useEffect(() => {
    const params = new URLSearchParams(location.search)
    const highlightParam = params.get('highlight')
    if (highlightParam) {
      setHighlightedId(highlightParam)
      // Clear the URL parameter
      navigate('/properties', { replace: true })
      // Clear the highlight after 5 seconds
      setTimeout(() => setHighlightedId(null), 5000)
    }
  }, [location.search, navigate])

  // Scroll to highlighted property once data is loaded
  useEffect(() => {
    if (highlightedId && !isLoading && allFlats.length > 0) {
      const ref = propertyRefs.current[highlightedId]
      if (ref) {
        setTimeout(() => {
          ref.scrollIntoView({ behavior: 'smooth', block: 'center' })
        }, 100)
      }
    }
  }, [highlightedId, isLoading, allFlats])

  useEffect(() => {
    if (hasLoaded.current) return
    hasLoaded.current = true
    loadProperties()
  }, [])

  const loadProperties = async () => {
    try {
      setIsLoading(true)
      const flats = await getFlats()
      setAllFlats(flats)
    } catch (error) {
      toast.error('Failed to load properties')
    } finally {
      setIsLoading(false)
    }
  }

  const handleDelete = async (id: string) => {
    if (!confirm('Delete this property? This action cannot be undone.')) return
    try {
      await deleteFlat(id)
      setAllFlats(allFlats.filter(f => f.id !== id))
      toast.success(t('common.success'), {
        duration: 4000,
        icon: <Trash2 size={20} />,
        style: { background: '#10b981', color: '#fff' },
      })
      setMenuOpenId(null)
      if (expandedId === id) setExpandedId(null)
    } catch (error: any) {
      const errorMsg = getFriendlyError(error, 'Failed to delete property')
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
      // Delete all selected properties
      await Promise.all(selectedIds.map(id => deleteFlat(id)))
      setAllFlats(allFlats.filter(f => !selectedIds.includes(f.id)))
      toast.success(`${selectedIds.length} properties deleted successfully!`, {
        duration: 4000,
        icon: <Trash2 size={20} />,
        style: { background: '#10b981', color: '#fff' },
      })
      setSelectedIds([])
    } catch (error: any) {
      const errorMsg = getFriendlyError(error, 'Failed to delete properties')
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
    if (selectedIds.length === filteredFlats.length) {
      setSelectedIds([])
    } else {
      setSelectedIds(filteredFlats.map(f => f.id))
    }
  }

  const handleExpand = (flatId: string) => {
    if (expandedId === flatId) {
      setExpandedId(null)
    } else {
      setExpandedId(flatId)
    }
  }

  // Reset all filters
  const resetFilters = () => {
    setSearchTerm('')
    setFilterBhk('')
    setFilterFurnishing('')
    setFilterFacing('')
    setFilterBalconies('')
    setFilterAvailability('')
    setFilterRentMin('')
    setFilterRentMax('')
  }

  // Check if any filter is active
  const hasActiveFilters = searchTerm || filterBhk || filterFurnishing || filterFacing || filterBalconies || filterAvailability || filterRentMin || filterRentMax

  // Comprehensive filter logic
  const filteredFlats = allFlats
    .filter(flat => {
      // Text search - search across S.NO, flat_no, location, community, BHK
      if (searchTerm) {
        const search = searchTerm.toLowerCase()
        // Check if search is numeric (for S.NO search)
        const isNumeric = /^\d+$/.test(searchTerm.trim())
        const matchesText =
          (isNumeric && (flat as any).s_no?.toString() === searchTerm.trim()) ||  // Exact S.NO match
          flat.flat_no?.toLowerCase().includes(search) ||
          flat.location?.toLowerCase().includes(search) ||
          flat.community_name?.toLowerCase().includes(search) ||
          `${flat.bhk_type} bhk`.includes(search) ||
          `${flat.bhk_type}bhk`.includes(search) ||
          flat.facing?.toLowerCase().includes(search) ||
          flat.furnishing_type?.toLowerCase().replace('_', ' ').includes(search)

        if (!matchesText) return false
      }

      // BHK filter
      if (filterBhk && flat.bhk_type !== parseInt(filterBhk)) return false

      // Furnishing filter
      if (filterFurnishing && flat.furnishing_type !== filterFurnishing) return false

      // Facing filter
      if (filterFacing && flat.facing !== filterFacing) return false

      // Balconies filter
      if (filterBalconies) {
        const balconies = flat.Balconies || 0
        if (filterBalconies === '3') {
          if (balconies < 3) return false
        } else {
          if (balconies !== parseInt(filterBalconies)) return false
        }
      }

      // Availability filter
      if (filterAvailability) {
        const isAvailable = flat.available
        if (filterAvailability === 'true' && !isAvailable) return false
        if (filterAvailability === 'false' && isAvailable) return false
      }

      // Rent min filter
      if (filterRentMin) {
        const minRent = parseInt(filterRentMin)
        if (flat.rent < minRent) return false
      }

      // Rent max filter
      if (filterRentMax) {
        const maxRent = parseInt(filterRentMax)
        if (flat.rent > maxRent) return false
      }

      return true
    })
    .sort((a, b) => {
      // Sort: not closed first, closed last
      const aStatus = (a as any).deal_status || 'available'
      const bStatus = (b as any).deal_status || 'available'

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
    return new Intl.NumberFormat('en-IN', {
      style: 'currency',
      currency: 'INR',
      maximumFractionDigits: 0,
    }).format(value)
  }

  const getScoreColor = (score: number) => {
    if (score >= 70) return 'bg-emerald-100 text-emerald-700 border-emerald-200'
    if (score >= 50) return 'bg-amber-100 text-amber-700 border-amber-200'
    return 'bg-red-100 text-red-700 border-red-200'
  }

  return (
    <AppLayout title="Properties">
      <div className="p-4 sm:p-6 lg:p-8 bg-slate-100 min-h-full">
        {/* Page Header */}
        <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 mb-6">
          <div>
            <h1 className="text-2xl sm:text-3xl font-bold text-slate-900">{t('properties.title')}</h1>
            <p className="text-sm text-slate-500 mt-1">Manage and track all your property listings</p>
          </div>
          <Button
            onClick={() => setShowAddModal(true)}
            className="gap-2 w-full sm:w-auto bg-indigo-600 hover:bg-indigo-700 text-white rounded-lg h-11"
          >
            <Plus className="w-4 h-4" />
            {t('properties.add_new')}
          </Button>
        </div>

        {/* Recent Properties Card */}
        <div className="bg-white rounded-2xl border border-slate-200 overflow-hidden">
          {/* Card Header with Search and Filters */}
          <div className="p-4 sm:p-6 border-b border-slate-100">
            <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 mb-4">
              <div className="flex items-center gap-3">
                {filteredFlats.length > 0 && (
                  <div className="flex items-center">
                    <input
                      type="checkbox"
                      checked={selectedIds.length === filteredFlats.length && filteredFlats.length > 0}
                      onChange={toggleSelectAll}
                      className="w-4 h-4 text-indigo-600 border-slate-300 rounded focus:ring-indigo-500 cursor-pointer"
                    />
                  </div>
                )}
                <div>
                  <h2 className="text-lg font-bold text-slate-900">Recent Properties</h2>
                  {selectedIds.length > 0 && (
                    <p className="text-sm text-indigo-600 font-medium">{selectedIds.length} selected</p>
                  )}
                </div>
              </div>
              <div className="flex gap-2">
                {/* Search */}
                <div className="relative flex-1 sm:flex-initial">
                  <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-slate-400" />
                  <Input
                    placeholder="Search flat, location, BHK..."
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
                  Filters
                  {hasActiveFilters && <span className="w-2 h-2 bg-indigo-500 rounded-full" />}
                </Button>
              </div>
            </div>

            {/* Filter Dropdowns */}
            {showFilters && (
              <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-7 gap-3 pt-4 border-t border-slate-100">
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
                  value={filterFacing}
                  onChange={setFilterFacing}
                  options={facingFilterOptions}
                  placeholder="All Facing"
                />
                <CustomSelectStandard
                  value={filterBalconies}
                  onChange={setFilterBalconies}
                  options={balconyFilterOptions}
                  placeholder="All Balconies"
                />
                <CustomSelectStandard
                  value={filterAvailability}
                  onChange={setFilterAvailability}
                  options={availabilityFilterOptions}
                  placeholder="All"
                />
                <Input
                  type="number"
                  placeholder="Min Rent"
                  value={filterRentMin}
                  onChange={(e) => setFilterRentMin(e.target.value)}
                  className="h-10 bg-slate-50 border-slate-200"
                />
                <Input
                  type="number"
                  placeholder="Max Rent"
                  value={filterRentMax}
                  onChange={(e) => setFilterRentMax(e.target.value)}
                  className="h-10 bg-slate-50 border-slate-200"
                />
                {hasActiveFilters && (
                  <Button variant="ghost" onClick={resetFilters} className="h-10 text-slate-500 hover:text-slate-700">
                    <X className="w-4 h-4 mr-1" /> Clear
                  </Button>
                )}
              </div>
            )}
          </div>

          {/* Stats Row */}
          <div className="flex gap-4 p-4 sm:px-6 border-b border-slate-100 overflow-x-auto">
            <div className="flex items-center gap-2 text-sm">
              <span className="text-slate-500">Total:</span>
              <span className="font-bold text-slate-900">{allFlats.length}</span>
            </div>
            <div className="flex items-center gap-2 text-sm">
              <span className="w-2 h-2 rounded-full bg-emerald-500"></span>
              <span className="text-slate-500">Available:</span>
              <span className="font-bold text-emerald-600">{allFlats.filter(f => f.available).length}</span>
            </div>
            <div className="flex items-center gap-2 text-sm">
              <span className="w-2 h-2 rounded-full bg-amber-500"></span>
              <span className="text-slate-500">Occupied:</span>
              <span className="font-bold text-amber-600">{allFlats.filter(f => !f.available).length}</span>
            </div>
          </div>

          {/* Property List */}
          <div className="p-4 sm:p-6">
            {isLoading ? (
              <div className="flex items-center justify-center py-16">
                <Loader2 className="w-8 h-8 animate-spin text-indigo-600" />
              </div>
            ) : filteredFlats.length > 0 ? (
              <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
                {filteredFlats.map((flat) => {
                  const isExpanded = expandedId === flat.id

                  const isHighlighted = highlightedId === flat.id

                  return (
                    <div
                      key={flat.id}
                      ref={(el) => { propertyRefs.current[flat.id] = el }}
                      className={`bg-white rounded-xl border transition-all ${isHighlighted
                        ? 'ring-4 ring-emerald-500 ring-opacity-50 border-emerald-500 shadow-xl animate-pulse'
                        : isExpanded
                          ? 'ring-2 ring-indigo-500 border-slate-200'
                          : 'border-slate-200 hover:shadow-lg hover:border-slate-300'
                        }`}
                    >
                      {/* Card Header */}
                      <div className="p-4 border-b border-slate-100">
                        <div className="flex items-start justify-between">
                          <div className="flex items-start gap-3">
                            <div className="flex items-center pt-1">
                              <input
                                type="checkbox"
                                checked={selectedIds.includes(flat.id)}
                                onChange={() => toggleSelection(flat.id)}
                                onClick={(e) => e.stopPropagation()}
                                className="w-4 h-4 text-indigo-600 border-slate-300 rounded focus:ring-indigo-500 cursor-pointer"
                              />
                            </div>
                            <div className={`w-10 h-10 rounded-xl flex items-center justify-center ${flat.available ? 'bg-emerald-100' : 'bg-slate-100'}`}>
                              <Building className={`w-5 h-5 ${flat.available ? 'text-emerald-600' : 'text-slate-400'}`} />
                            </div>
                            <div>
                              <div className="flex items-center gap-2">
                                <span className="text-xs text-slate-400 font-medium">S.NO: {(flat as any).s_no ?? '-'}</span>
                              </div>
                              <h3 className="font-bold text-slate-900">{flat.flat_no}</h3>
                              <p className="text-sm text-slate-500">{flat.bhk_type} BHK</p>
                            </div>
                          </div>

                          {/* Menu */}
                          <div className="relative">
                            <button
                              onClick={() => setMenuOpenId(menuOpenId === flat.id ? null : flat.id)}
                              className="p-2 hover:bg-slate-100 rounded-lg transition-colors"
                            >
                              <MoreHorizontal className="w-4 h-4 text-slate-400" />
                            </button>

                            {menuOpenId === flat.id && (
                              <>
                                <div className="fixed inset-0 z-40" onClick={() => setMenuOpenId(null)} />
                                <div className="absolute right-0 mt-1 w-40 bg-white border border-slate-200 rounded-xl shadow-xl z-50 overflow-hidden">
                                  <button
                                    onClick={() => { setEditingId(flat.id); setMenuOpenId(null) }}
                                    className="w-full text-left px-4 py-3 text-sm text-slate-700 hover:bg-slate-50 flex items-center gap-2"
                                  >
                                    <Pencil className="w-4 h-4" /> {t('common.edit')}
                                  </button>
                                  <button
                                    onClick={() => { setDealClosureId(flat.id); setMenuOpenId(null) }}
                                    className="w-full text-left px-4 py-3 text-sm text-indigo-600 hover:bg-indigo-50 flex items-center gap-2"
                                  >
                                    <CheckCircle2 className="w-4 h-4" /> Mark Deal
                                  </button>
                                  <div className="border-t border-slate-100" />
                                  <button
                                    onClick={() => { handleDelete(flat.id); setMenuOpenId(null) }}
                                    className="w-full text-left px-4 py-3 text-sm font-medium text-red-600 hover:bg-red-50 flex items-center gap-2 transition-colors"
                                  >
                                    <Trash2 className="w-4 h-4" /> {t('properties.delete')}
                                  </button>
                                </div>
                              </>
                            )}
                          </div>
                        </div>
                      </div>

                      {/* Card Body */}
                      <div className="p-4 space-y-3">
                        <div className="flex items-center gap-2 text-sm text-slate-600">
                          <MapPin className="w-4 h-4 text-slate-400 flex-shrink-0" />
                          <span className="truncate">{flat.location || flat.community_name || 'N/A'}</span>
                        </div>

                        <div className="grid grid-cols-2 gap-3">
                          <div className="bg-slate-50 rounded-lg p-2.5">
                            <p className="text-xs text-slate-500">{t('properties.rent')}</p>
                            <p className="text-sm font-bold text-slate-900">{formatCurrency(flat.rent)}</p>
                          </div>
                          <div className="bg-slate-50 rounded-lg p-2.5">
                            <p className="text-xs text-slate-500">{t('properties.size')}</p>
                            <p className="text-sm font-bold text-slate-900">{flat.sft} sqft</p>
                          </div>
                        </div>

                        <div className="flex flex-wrap gap-2">
                          {flat.facing && (
                            <span className="px-2 py-1 bg-blue-50 text-blue-700 text-xs rounded-full">{flat.facing}</span>
                          )}
                          {flat.furnishing_type && (
                            <span className="px-2 py-1 bg-purple-50 text-purple-700 text-xs rounded-full capitalize">
                              {flat.furnishing_type.replace('_', ' ')}
                            </span>
                          )}
                        </div>
                      </div>

                      {/* Expandable Matches Section */}
                      {isExpanded && (
                        <div className="border-t border-slate-200 bg-slate-50">
                          <div className="p-4">
                            <div className="flex items-center gap-2 mb-3">
                              <Users className="w-4 h-4 text-indigo-600" />
                              <h4 className="font-semibold text-slate-900 text-sm">Matching Tenants</h4>
                            </div>
                            <MatchList type="flat" parentId={flat.id} />
                          </div>
                        </div>
                      )}

                      {/* Card Footer */}
                      <div className="px-4 py-3 bg-slate-50 border-t border-slate-100 flex items-center justify-between">
                        <div className="flex items-center gap-2">
                          <span className={`px-3 py-1 rounded-full text-xs font-medium ${flat.available ? 'bg-emerald-100 text-emerald-700' : 'bg-slate-200 text-slate-600'}`}>
                            {flat.available ? 'Available' : 'Occupied'}
                          </span>
                          {(flat as any).deal_status && (flat as any).deal_status !== 'available' && (
                            <span className={`px-3 py-1 rounded-full text-xs font-medium flex items-center gap-1 ${(flat as any).deal_status === 'closed'
                              ? 'bg-blue-100 text-blue-700'
                              : 'bg-amber-100 text-amber-700'
                              }`}>
                              {(flat as any).deal_status === 'closed' ? (
                                <><CheckCircle2 className="w-3 h-3" /> Closed</>
                              ) : (
                                <><XCircle className="w-3 h-3" /> Not Closed</>
                              )}
                            </span>
                          )}
                        </div>
                        <button
                          onClick={() => handleExpand(flat.id)}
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
                <Building className="w-16 h-16 text-slate-200 mx-auto mb-4" />
                <h3 className="text-lg font-bold text-slate-900 mb-2">
                  {searchTerm ? t('properties.no_results') : t('properties.no_properties')}
                </h3>
                <p className="text-sm text-slate-500 mb-6">
                  {searchTerm ? t('properties.try_different') : t('properties.add_first')}
                </p>
                {!searchTerm && (
                  <Button onClick={() => setShowAddModal(true)} className="gap-2 bg-indigo-600 hover:bg-indigo-700">
                    <Plus className="w-4 h-4" /> Add Property
                  </Button>
                )}
              </div>
            )}
          </div>
        </div>
      </div>

      {/* Floating Bulk Delete Button */}
      {selectedIds.length > 0 && (
        <div className="fixed bottom-8 left-1/2 transform -translate-x-1/2 z-40 animate-in slide-in-from-bottom">
          <div className="bg-white rounded-full shadow-2xl border-2 border-red-200 px-6 py-3 flex items-center gap-4">
            <span className="text-sm font-semibold text-slate-700">
              {t('properties.items_selected', { count: selectedIds.length })}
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
      )}

      {/* Add Property Modal */}
      {showAddModal && (
        <PropertyModal
          onClose={() => setShowAddModal(false)}
          onSave={async (data) => {
            try {
              const created = await createFlat(data)
              setAllFlats([created, ...allFlats])
              setShowAddModal(false)
              toast.success('Property added successfully!', {
                duration: 4000,
                icon: '🏠',
                style: { background: '#10b981', color: '#fff' },
              })
              // Calculate matches for the new property in the background
              calculateMatches().catch(() => { })
            } catch (error: any) {
              // The error is already parsed in PropertyModal, but we catch it here to show toast
              const errorMsg = getFriendlyError(error, 'Failed to add property')
              toast.error(errorMsg, {
                duration: 5000,
                style: { background: '#ef4444', color: '#fff' },
              })
            }
          }}
        />
      )}

      {/* Edit Property Modal */}
      {editingId && (
        <PropertyModal
          property={allFlats.find(f => f.id === editingId)}
          onClose={() => setEditingId(null)}
          onSave={async (data) => {
            try {
              const updated = await updateFlat(editingId, data)
              setAllFlats(allFlats.map(f => f.id === editingId ? updated : f))
              setEditingId(null)
              toast.success('Property updated successfully!', {
                duration: 4000,
                icon: '✅',
                style: { background: '#10b981', color: '#fff' },
              })
              // Recalculate matches after update
              calculateMatches().catch(() => { })
            } catch (error: any) {
              const errorMsg = getFriendlyError(error, 'Failed to update property')
              toast.error(errorMsg, {
                duration: 5000,
                style: { background: '#ef4444', color: '#fff' },
              })
            }
          }}
        />
      )}

      {/* Deal Closure Modal */}
      {dealClosureId && (
        <DealClosureModal
          item={allFlats.find(f => f.id === dealClosureId)!}
          itemType="property"
          onClose={() => {
            setDealClosureId(null)
            loadProperties()
          }}
          onSuccess={() => {
            // Do nothing here, let the success modal UI persist
          }}
        />
      )}
    </AppLayout>
  )
}

// Property Modal Component
function PropertyModal({ property, onClose, onSave }: {
  property?: Flat
  onClose: () => void
  onSave: (data: any) => Promise<void>
}) {
  const [isSubmitting, setIsSubmitting] = useState(false)
  const [formData, setFormData] = useState({
    flat_no: property?.flat_no || '',
    bhk_type: property?.bhk_type || 2,
    rent: property?.rent || 0,
    sft: property?.sft || 0,
    facing: property?.facing || '',
    location: property?.location || '',
    community_name: property?.community_name || '',
    furnishing_type: property?.furnishing_type || '',
    available: property?.available ?? true,
    available_from: property?.available_from || '',
    balconies: property?.Balconies || 0,
    floor: (property as any)?.floor ?? null,              // Floor number
    owner_name: (property as any)?.owner_name || '',      // Direct column
    owner_contact: (property as any)?.phone || '',        // Phone column for owner contact
    agent: (property as any)?.agent || '',                // Agent column
    notes: (property as any)?.notes || '',                // Direct column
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

    // Build the data to send - map to actual table columns
    const dataToSend = {
      flat_no: formData.flat_no,
      bhk_type: formData.bhk_type,
      rent: formData.rent,
      sft: formData.sft,
      facing: formData.facing,
      location: formData.location,
      community_name: formData.community_name,
      furnishing_type: formData.furnishing_type,
      available: formData.available,
      available_from: formData.available_from || null,
      Balconies: formData.balconies,  // Send number directly (0 = no balcony, 1, 2, etc.)
      floor: formData.floor !== null && formData.floor !== '' ? parseInt(String(formData.floor)) : null,  // Floor number
      owner_name: formData.owner_name || null,        // Direct column in flats table
      phone: normalizePhone(formData.owner_contact),  // Normalize phone: remove spaces, dashes
      agent: formData.agent || null,                   // Agent column in flats table
      notes: formData.notes || null,                   // Direct column in flats table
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

  // Facing options - show full names, send short codes
  const facingOptions = [
    { value: '', label: 'Select Direction' },
    { value: 'N', label: 'North' },
    { value: 'S', label: 'South' },
    { value: 'E', label: 'East' },
    { value: 'W', label: 'West' },
    { value: 'NE', label: 'North-East' },
    { value: 'NW', label: 'North-West' },
    { value: 'SE', label: 'South-East' },
    { value: 'SW', label: 'South-West' },
  ]

  const furnishingOptions = [
    { value: '', label: 'Select Type' },
    { value: 'fully', label: 'Fully Furnished' },
    { value: 'semi', label: 'Semi Furnished' },
    { value: 'unfurnished', label: 'Unfurnished' },
  ]

  const balconyOptions = [
    { value: '0', label: 'No Balcony' },
    { value: '1', label: '1 Balcony' },
    { value: '2', label: '2 Balconies' },
    { value: '3', label: '3 Balconies' },
    { value: '4', label: '4 Balconies' },
    { value: '5', label: '5 Balconies' },
  ]

  const floorOptions = [
    { value: '', label: 'Select Floor' },
    { value: '0', label: 'Ground Floor' },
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
    { value: '11', label: '11th Floor' },
    { value: '12', label: '12th Floor' },
    { value: '13', label: '13th Floor' },
    { value: '14', label: '14th Floor' },
    { value: '15', label: '15th Floor' },
    { value: '16', label: '16th Floor' },
    { value: '17', label: '17th Floor' },
    { value: '18', label: '18th Floor' },
    { value: '19', label: '19th Floor' },
    { value: '20', label: '20th Floor' },
    { value: '25', label: '20+ Floor' },
  ]

  return (
    <div className="fixed inset-0 z-50 flex items-end sm:items-center justify-center">
      <div className="absolute inset-0 bg-black/50" onClick={onClose} />
      <div className="relative w-full sm:max-w-lg bg-white rounded-t-3xl sm:rounded-2xl max-h-[90vh] overflow-y-auto">
        <div className="sticky top-0 bg-white border-b border-slate-200 px-4 sm:px-6 py-4 flex items-center justify-between z-10">
          <h2 className="text-lg font-bold text-slate-900">{property ? 'Edit Property' : 'Add Property'}</h2>
          <button onClick={onClose} className="p-2 hover:bg-slate-100 rounded-lg">
            <X className="w-5 h-5 text-slate-500" />
          </button>
        </div>

        <form onSubmit={handleSubmit} className="p-4 sm:p-6 space-y-5">
          {/* Basic Info */}
          <div>
            <label className="block text-sm font-medium text-slate-700 mb-2">Flat No *</label>
            <Input value={formData.flat_no} onChange={(e) => setFormData({ ...formData, flat_no: e.target.value })} placeholder="e.g., A-101" required className="h-12 bg-slate-50 border-slate-200" />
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
              <label className="block text-sm font-medium text-slate-700 mb-2">Rent (₹) *</label>
              <Input type="number" value={formData.rent || ''} onChange={(e) => setFormData({ ...formData, rent: parseInt(e.target.value) || 0 })} placeholder="25000" required className="h-12 bg-slate-50 border-slate-200" />
            </div>
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Area (sqft) *</label>
              <Input type="number" value={formData.sft || ''} onChange={(e) => setFormData({ ...formData, sft: parseInt(e.target.value) || 0 })} placeholder="1200" required className="h-12 bg-slate-50 border-slate-200" />
            </div>
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Floor</label>
              <CustomSelectStandard
                value={formData.floor !== null && formData.floor !== '' ? String(formData.floor) : ''}
                onChange={(val) => setFormData({ ...formData, floor: val === '' ? null : parseInt(val) })}
                options={floorOptions}
                placeholder="Select"
              />
            </div>
          </div>

          <div>
            <label className="block text-sm font-medium text-slate-700 mb-2">Balconies</label>
            <CustomSelectStandard
              value={String(formData.balconies)}
              onChange={(val) => setFormData({ ...formData, balconies: parseInt(val) })}
              options={balconyOptions}
              placeholder="Select"
            />
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Facing</label>
              <CustomSelectStandard
                value={formData.facing}
                onChange={(val) => setFormData({ ...formData, facing: val as any })}
                options={facingOptions}
                placeholder="Select"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Furnishing</label>
              <CustomSelectStandard
                value={formData.furnishing_type}
                onChange={(val) => setFormData({ ...formData, furnishing_type: val })}
                options={furnishingOptions}
                placeholder="Select"
              />
            </div>
          </div>

          <div>
            <label className="block text-sm font-medium text-slate-700 mb-2">Location *</label>
            <Input value={formData.location} onChange={(e) => setFormData({ ...formData, location: e.target.value })} placeholder="e.g., Whitefield" required className="h-12 bg-slate-50 border-slate-200" />
          </div>

          <div>
            <label className="block text-sm font-medium text-slate-700 mb-2">Community/Apartment Name</label>
            <Input value={formData.community_name} onChange={(e) => setFormData({ ...formData, community_name: e.target.value })} placeholder="e.g., Prestige Lakeside" className="h-12 bg-slate-50 border-slate-200" />
          </div>

          <div>
            <label className="block text-sm font-medium text-slate-700 mb-2">Available From</label>
            <Input
              type="date"
              value={formData.available_from}
              onChange={(e) => setFormData({ ...formData, available_from: e.target.value })}
              className="h-12 bg-slate-50 border-slate-200"
            />
          </div>

          {/* Owner Details */}
          <div className="pt-2 border-t border-slate-100">
            <h3 className="text-sm font-semibold text-slate-900 mb-4">Owner Details</h3>
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Owner Name</label>
              <Input
                value={formData.owner_name}
                onChange={(e) => setFormData({ ...formData, owner_name: e.target.value })}
                placeholder="e.g., John Doe"
                className="h-12 bg-slate-50 border-slate-200"
              />
            </div>
            <div>
              <label className="block text-sm font-medium text-slate-700 mb-2">Owner Contact</label>
              <Input
                value={formData.owner_contact}
                onChange={(e) => setFormData({ ...formData, owner_contact: e.target.value })}
                placeholder="+91 98765 43210"
                className="h-12 bg-slate-50 border-slate-200"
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

          {/* Availability Toggle */}
          <div className="flex items-center justify-between p-4 bg-slate-50 rounded-xl">
            <div>
              <p className="font-medium text-slate-900">Available</p>
              <p className="text-sm text-slate-500">Property is available for rent</p>
            </div>
            <button type="button" onClick={() => setFormData({ ...formData, available: !formData.available })} className={`w-12 h-7 rounded-full transition-colors ${formData.available ? 'bg-emerald-500' : 'bg-slate-300'}`}>
              <div className={`w-5 h-5 bg-white rounded-full shadow transition-transform ${formData.available ? 'translate-x-6' : 'translate-x-1'}`} />
            </button>
          </div>

          {/* Notes */}
          <div>
            <label className="block text-sm font-medium text-slate-700 mb-2">Notes</label>
            <textarea
              value={formData.notes}
              onChange={(e) => setFormData({ ...formData, notes: e.target.value })}
              placeholder="Any additional notes about the property..."
              rows={3}
              className="w-full px-4 py-3 bg-slate-50 border border-slate-200 rounded-xl text-slate-900 placeholder:text-slate-400 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent resize-none"
            />
          </div>

          <div className="pt-4 pb-safe">
            <Button type="submit" disabled={isSubmitting} className="w-full h-12 text-base bg-indigo-600 hover:bg-indigo-700">
              {isSubmitting ? <Loader2 className="w-5 h-5 animate-spin" /> : <>{property ? 'Update' : 'Add'} Property</>}
            </Button>
          </div>
        </form>
      </div>
    </div>
  )
}
