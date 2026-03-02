import { useState, useEffect } from 'react'
import { AppLayout } from '@/components/AppLayout'
import { useDeals } from '@/hooks/useDeals'
import { Loader2, FileText, Calendar, MapPin, Search } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { InvoiceModal } from '@/components/InvoiceModal'
import { useAuth } from '@/contexts/auth-context'
import { supabase } from '@/lib/supabase'
import { useTranslation } from 'react-i18next'

export function DealsPage() {
    const { t } = useTranslation()
    const { deals, loading } = useDeals()
    const { agentId } = useAuth()
    const [searchTerm, setSearchTerm] = useState('')
    const [selectedDeal, setSelectedDeal] = useState<any>(null)
    const [agentGst, setAgentGst] = useState<any>(null)

    useEffect(() => {
        const fetchGst = async () => {
            if (!agentId) return
            const { data } = await supabase
                .from('agents')
                .select('metadata')
                .eq('id', agentId)
                .maybeSingle()

            if (data?.metadata?.gst_details) {
                setAgentGst(data.metadata.gst_details)
            }
        }
        fetchGst()
    }, [agentId])

    const filteredDeals = deals.filter(deal =>
        deal.location?.toLowerCase().includes(searchTerm.toLowerCase()) ||
        deal.bhk_type?.toLowerCase().includes(searchTerm.toLowerCase())
    )

    const formatCurrency = (value: number) => {
        return new Intl.NumberFormat('en-IN', {
            style: 'currency',
            currency: 'INR',
            maximumFractionDigits: 0,
        }).format(value)
    }

    return (
        <AppLayout title={t('deals.title')}>
            <div className="p-4 sm:p-6 lg:p-8 bg-slate-100 min-h-full">
                {/* Header */}
                <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 mb-6">
                    <div>
                        <h1 className="text-2xl sm:text-3xl font-bold text-slate-900">{t('deals.title')}</h1>
                        <p className="text-sm text-slate-500 mt-1">{t('deals.subtitle')}</p>
                    </div>

                    <div className="relative w-full sm:w-72">
                        <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-slate-400" />
                        <Input
                            placeholder={t('deals.search_placeholder')}
                            value={searchTerm}
                            onChange={(e) => setSearchTerm(e.target.value)}
                            className="pl-10 h-11 bg-white border-slate-200 rounded-xl"
                        />
                    </div>
                </div>

                {/* Deals List */}
                {loading ? (
                    <div className="flex items-center justify-center py-20">
                        <Loader2 className="w-8 h-8 animate-spin text-indigo-600" />
                    </div>
                ) : filteredDeals.length > 0 ? (
                    <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
                        {filteredDeals.map((deal) => (
                            <div
                                key={deal.id}
                                className="bg-white rounded-2xl border border-slate-200 overflow-hidden hover:shadow-xl transition-all group"
                            >
                                <div className="p-5">
                                    <div className="flex items-start justify-between mb-4">
                                        <div className="w-12 h-12 bg-indigo-50 rounded-xl flex items-center justify-center text-indigo-600">
                                            <FileText className="w-6 h-6" />
                                        </div>
                                        <div className="text-right">
                                            <p className="text-xs font-bold text-slate-400 uppercase tracking-wider">{t('deals.closed_value')}</p>
                                            <p className="text-xl font-black text-indigo-600">{formatCurrency(deal.rent_amount || 0)}</p>
                                        </div>
                                    </div>

                                    <h3 className="text-lg font-bold text-slate-900 mb-1">{t('deals.flat', { type: deal.bhk_type })}</h3>

                                    <div className="space-y-2 mt-4">
                                        <div className="flex items-center gap-2 text-sm text-slate-600">
                                            <MapPin className="w-4 h-4 text-slate-400" />
                                            <span>{deal.location}</span>
                                        </div>
                                        <div className="flex items-center gap-2 text-sm text-slate-600">
                                            <Calendar className="w-4 h-4 text-slate-400" />
                                            <span>{t('deals.closed_on', { date: deal.deal_closed_date ? new Date(deal.deal_closed_date).toLocaleDateString('en-IN', { day: 'numeric', month: 'long', year: 'numeric' }) : 'N/A' })}</span>
                                        </div>
                                    </div>

                                    <div className="mt-6">
                                        <Button
                                            onClick={() => setSelectedDeal(deal)}
                                            className="w-full bg-slate-900 hover:bg-indigo-600 text-white gap-2 h-11 rounded-xl transition-all"
                                        >
                                            <FileText className="w-4 h-4" />
                                            {t('deals.view_invoice')}
                                        </Button>
                                    </div>
                                </div>

                                <div className="px-5 py-3 bg-slate-50 border-t border-slate-100 flex items-center justify-between">
                                    <span className="text-[10px] font-bold text-slate-400 uppercase tracking-widest">
                                        {t('deals.id')}: {deal.id.slice(0, 8)}
                                    </span>
                                    <span className="px-2 py-0.5 bg-emerald-100 text-emerald-700 text-[10px] font-bold rounded uppercase">
                                        {t('deals.rented')}
                                    </span>
                                </div>
                            </div>
                        ))}
                    </div>
                ) : (
                    <div className="bg-white rounded-3xl border border-slate-200 border-dashed p-12 text-center">
                        <div className="w-16 h-16 bg-slate-50 rounded-2xl flex items-center justify-center mx-auto mb-4">
                            <FileText className="w-8 h-8 text-slate-300" />
                        </div>
                        <h3 className="text-lg font-bold text-slate-900">{t('deals.no_deals')}</h3>
                        <p className="text-slate-500 mt-1 max-w-xs mx-auto">
                            {searchTerm ? t('deals.no_results') : t('deals.empty_desc')}
                        </p>
                    </div>
                )}
            </div>

            {selectedDeal && (
                <InvoiceModal
                    onClose={() => setSelectedDeal(null)}
                    agentGst={agentGst || {}}
                    deal={{
                        tenantName: 'Tenant', // In history we might not have the original name if it was deleted
                        propertyInfo: `${selectedDeal.bhk_type} @ ${selectedDeal.location}`,
                        rentAmount: selectedDeal.rent_amount || 0,
                        closedDate: selectedDeal.deal_closed_date || new Date().toISOString()
                    }}
                />
            )}
        </AppLayout>
    )
}
