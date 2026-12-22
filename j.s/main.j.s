// ==========================================
// 1. إدارة البيانات، النسخ الاحتياطي، والثيمات
// ==========================================
const todayStr = new Date().toISOString().split('T')[0];

const defaultDB = {
    lands: [
        { id: 'L1', plot: '101', triangle: 'مثلث 1', city: 'بني سويف الجديدة', areaName: 'شرق النيل', district: 'الحي الأول', neighborhood: 'المجاورة 2', size: 400, price: 1200000, status: 'متاحة', owner: 'أحمد محمود', lat: 29.075, lng: 31.115, files: ['كروكي.pdf'], lastFollowup: '2026-10-01' },
        { id: 'L2', plot: '204', triangle: 'ثلث 3', city: 'بني سويف الجديدة', areaName: 'شرق النيل', district: 'الحي الثاني', neighborhood: 'المجاورة 5', size: 550, price: 1850000, status: 'محجوزة', owner: 'شركة النور', lat: 29.068, lng: 31.102, files: ['صورة_الموقع.jpg'], lastFollowup: todayStr },
        { id: 'L3', plot: '310', triangle: '', city: 'أكتوبر الجديدة', areaName: 'غرب المطار', district: 'الحي الرابع', neighborhood: 'المجاورة 1', size: 350, price: 950000, status: 'مباعة', owner: 'خالد حسن', lat: 29.055, lng: 31.088, files: [], lastFollowup: todayStr }
    ],
    clients: [
        { id: 'C1', name: 'محمد علي سعيد', phone: '01012345678', lastFollowup: '2026-12-10', nextCall: todayStr, notes: 'مهتم بقطعة 204' },
        { id: 'C2', name: 'طارق إبراهيم', phone: '01198765432', lastFollowup: '2026-12-01', nextCall: '2026-12-25', notes: 'تم التعاقد على قطعة 310' }
    ],
    owners: [
        { id: 'O1', name: 'أحمد محمود', phone: '01200112233', notes: 'مالك أصلي' },
        { id: 'O2', name: 'شركة النور', phone: '01055667788', notes: 'توكيل عام' }
    ],
    sales: [
        { id: 'S1', landId: 'L2', plot: '204', clientName: 'محمد علي سعيد', clientPhone: '01012345678', type: 'محجوزة', price: 1850000, paid: 500000, contract: 'ناقص', date: '2026-12-10' },
        { id: 'S2', landId: 'L3', plot: '310', clientName: 'طارق إبراهيم', clientPhone: '01198765432', type: 'مباعة', price: 950000, paid: 950000, contract: 'مكتمل', date: '2026-11-20' }
    ],
    payments: [
        { id: 'P1', saleId: 'S1', clientName: 'محمد علي سعيد', plot: '204', amount: 500000, date: '2026-12-10', note: 'مقدم حجز' },
        { id: 'P2', saleId: 'S2', clientName: 'طارق إبراهيم', plot: '310', amount: 950000, date: '2026-11-20', note: 'سداد كامل المبلغ' }
    ],
    archive: [],
    activities: [
        { action: 'تسجيل حجز', detail: 'حجز قطعة رقم 204 للعميل محمد علي سعيد', date: '2026-12-10' },
        { action: 'عملية بيع', detail: 'بيع قطعة رقم 310 للعميل طارق إبراهيم', date: '2026-11-20' }
    ]
};

let db = JSON.parse(localStorage.getItem('smartRealEstateDB')) || defaultDB;

function saveDB() {
    localStorage.setItem('smartRealEstateDB', JSON.stringify(db));
    if (typeof updateAllViews === 'function') updateAllViews();
}

function logActivity(action, detail) {
    db.activities.unshift({ action, detail, date: new Date().toISOString().split('T')[0] });
    if (db.activities.length > 30) db.activities.pop();
}

function setTheme(themeClass) {
    document.body.className = themeClass;
    localStorage.setItem('selectedTheme', themeClass);
}

const savedTheme = localStorage.getItem('selectedTheme');
if (savedTheme) document.body.className = savedTheme;

function exportDataJSON() {
    const dataStr = "data:text/json;charset=utf-8," + encodeURIComponent(JSON.stringify(db, null, 2));
    const a = document.createElement('a');
    a.setAttribute("href", dataStr);
    a.setAttribute("download", `real_estate_backup_${todayStr}.json`);
    document.body.appendChild(a);
    a.click();
    a.remove();
    showToast('تم تحميل النسخة الاحتياطية بنجاح');
}

function resetSystem() {
    if (!confirm('هل أنت متأكد؟ سيتم استبدال كل البيانات بالبيانات التجريبية.')) return;
    localStorage.removeItem('smartRealEstateDB');
    db = JSON.parse(JSON.stringify(defaultDB));
    saveDB();
    showToast('تمت إعادة ضبط النظام');
}

// ==========================================
// 2. التنبيهات الذكية، الخريطة، والرسوم البيانية
// ==========================================
let mapInstance = null;
let landsChartInstance = null;
let financeChartInstance = null;

function getSystemAlerts() {
    const alerts = [];
    const now = new Date();

    const plotCounts = {};
    db.lands.forEach(l => { plotCounts[l.plot] = (plotCounts[l.plot] || 0) + 1; });
    for (const [plot, count] of Object.entries(plotCounts)) {
        if (count > 1) {
            alerts.push({ type: 'danger', title: `تكرار رقم قطعة: ${plot}`, desc: `يوجد ${count} قطع مسجلة بنفس الرقم (${plot}).` });
        }
    }

    db.lands.forEach(l => {
        if (!l.triangle || !l.owner || !l.lat || !l.lng) {
            const missing = [];
            if (!l.triangle) missing.push('رقم المثلث/الثلث');
            if (!l.owner) missing.push('المالك');
            if (!l.lat || !l.lng) missing.push('إحداثيات الخريطة');
            alerts.push({ type: 'warning', title: `بيانات ناقصة - قطعة ${l.plot}`, desc: `البيانات المفقودة: ${missing.join('، ')}.` });
        }

        if (l.status === 'متاحة' && l.lastFollowup) {
            const diffDays = (now - new Date(l.lastFollowup)) / (1000 * 60 * 60 * 24);
            if (diffDays > 30) {
                alerts.push({ type: 'info', title: `أرض تحتاج متابعة: قطعة ${l.plot}`, desc: `آخر متابعة كانت منذ ${Math.floor(diffDays)} يوم.` });
            }
        }
    });

    db.clients.forEach(c => {
        if (c.nextCall && c.nextCall <= todayStr) {
            alerts.push({ type: 'danger', title: `موعد اتصال مستحق: ${c.name}`, desc: `الهاتف: ${c.phone} - الموعد: ${c.nextCall}` });
        }
    });

    db.sales.forEach(s => {
        if (s.contract === 'ناقص') {
            alerts.push({ type: 'warning', title: `عقد ناقص - قطعة ${s.plot}`, desc: `العميل: ${s.clientName}` });
        }
    });

    return alerts;
}

function initMap() {
    if (!mapInstance) {
        mapInstance = L.map('map-container').setView([29.0661, 31.0994], 12);
        L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', { attribution: '&copy; OpenStreetMap' }).addTo(mapInstance);
    } else {
        mapInstance.eachLayer(layer => { if (layer instanceof L.Marker) mapInstance.removeLayer(layer); });
    }

    db.lands.forEach(l => {
        if (l.lat && l.lng) {
            L.marker([l.lat, l.lng]).addTo(mapInstance)
                .bindPopup(`<b>قطعة رقم: ${l.plot}</b><br>${l.city}<br>${l.size} م²<br>${formatMoney(l.price)}<br>${l.status}`);
        }
    });
    mapInstance.invalidateSize();
}

function renderCharts() {
    const av = db.lands.filter(l => l.status === 'متاحة').length;
    const res = db.lands.filter(l => l.status === 'محجوزة').length;
    const sold = db.lands.filter(l => l.status === 'مباعة').length;

    if (landsChartInstance) landsChartInstance.destroy();
    landsChartInstance = new Chart(document.getElementById('landsChart'), {
        type: 'bar',
        data: { labels: ['متاحة', 'محجوزة', 'مباعة'], datasets: [{ label: 'عدد الأراضي', data: [av, res, sold], backgroundColor: ['#10b981', '#f59e0b', '#ef4444'] }] },
        options: { responsive: true, plugins: { legend: { display: false } } }
    });

    const totalPaid = db.sales.reduce((s, x) => s + Number(x.paid), 0);
    const totalRem = db.sales.reduce((s, x) => s + Math.max(0, Number(x.price) - Number(x.paid)), 0);

    if (financeChartInstance) financeChartInstance.destroy();
    financeChartInstance = new Chart(document.getElementById('financeChart'), {
        type: 'doughnut',
        data: { labels: ['المحصل', 'المتبقي'], datasets: [{ data: [totalPaid, totalRem], backgroundColor: ['#0f766e', '#ef4444'] }] }
    });

    document.getElementById('report-summary-text').innerHTML = `
        <p>• إجمالي عدد القطع: <strong>${db.lands.length}</strong> | العملاء: <strong>${db.clients.length}</strong></p>
        <p>• المحصل: <strong>${formatMoney(totalPaid)}</strong> | المتبقي: <strong>${formatMoney(totalRem)}</strong></p>
    `;
}

// ==========================================
// 3. التنقل، النماذج، وتحديث الواجهة
// ==========================================
function showToast(msg, isError = false) {
    const toast = document.getElementById('toast');
    toast.innerHTML = `<i class="fa-solid ${isError ? 'fa-circle-exclamation' : 'fa-circle-check'}"></i> ${msg}`;
    toast.style.background = isError ? 'var(--danger)' : 'var(--primary)';
    toast.style.display = 'flex';
    setTimeout(() => { toast.style.display = 'none'; }, 3500);
}

function formatMoney(num) { return Number(num || 0).toLocaleString('ar-EG') + ' ج.م'; }
function openModal(id) { document.getElementById(id).classList.add('open'); }
function closeModal(id) { document.getElementById(id).classList.remove('open'); }
function toggleSidebar() { document.getElementById('sidebar').classList.toggle('open'); }

const pageTitles = {
    dashboard: 'لوحة التحكم الرئيسية', lands: 'إدارة الأراضي والقطع', clients: 'ملفات العملاء',
    owners: 'بيانات الملاك', sales: 'إدارة المبيعات والحجوزات', accounts: 'الحسابات والمدفوعات',
    map: 'خريطة الأراضي', reports: 'التقارير المالية والإدارية', archive: 'الأرشيف',
    alerts: 'نظام التنبيهات والتذكير', settings: 'الإعدادات والصلاحيات'
};

function navigate(pageId) {
    document.querySelectorAll('.section-page').forEach(p => p.classList.remove('active'));
    document.querySelectorAll('.nav-link').forEach(l => l.classList.remove('active'));
    document.getElementById(`page-${pageId}`).classList.add('active');
    document.getElementById('current-page-title').textContent = pageTitles[pageId];
    const activeLink = document.querySelector(`.nav-link[onclick="navigate('${pageId}')"]`);
    if (activeLink) activeLink.classList.add('active');
    if (window.innerWidth <= 992) document.getElementById('sidebar').classList.remove('open');
    if (pageId === 'map') setTimeout(initMap, 150);
    if (pageId === 'reports') setTimeout(renderCharts, 150);
}

function handleGlobalSearch(val) {
    if (typeof renderLands === 'function') renderLands(val);
    if (typeof renderClients === 'function') renderClients(val);
}

function renderDashboard() {
    const totalLands = db.lands.length;
    const availableLands = db.lands.filter(l => l.status === 'متاحة').length;
    const reservedLands = db.lands.filter(l => l.status === 'محجوزة').length;
    const soldLands = db.lands.filter(l => l.status === 'مباعة').length;
    const totalValue = db.lands.reduce((sum, l) => sum + Number(l.price || 0), 0);
    const totalCollected = db.sales.reduce((sum, s) => sum + Number(s.paid || 0), 0);
    const totalRemaining = db.sales.reduce((sum, s) => sum + Math.max(0, Number(s.price || 0) - Number(s.paid || 0)), 0);

    document.getElementById('dashboard-stats').innerHTML = `
        <div class="stat-card info"><div class="stat-info"><h3>إجمالي الأراضي</h3><div class="value">${totalLands}</div></div><div class="stat-icon"><i class="fa-solid fa-layer-group"></i></div></div>
        <div class="stat-card success"><div class="stat-info"><h3>متاحة</h3><div class="value">${availableLands}</div></div><div class="stat-icon"><i class="fa-solid fa-check-circle"></i></div></div>
        <div class="stat-card warning"><div class="stat-info"><h3>محجوزة</h3><div class="value">${reservedLands}</div></div><div class="stat-icon"><i class="fa-solid fa-clock"></i></div></div>
        <div class="stat-card danger"><div class="stat-info"><h3>مباعة</h3><div class="value">${soldLands}</div></div><div class="stat-icon"><i class="fa-solid fa-handshake"></i></div></div>
        <div class="stat-card"><div class="stat-info"><h3>قيمة الأراضي</h3><div class="value" style="font-size:17px">${formatMoney(totalValue)}</div></div><div class="stat-icon"><i class="fa-solid fa-landmark"></i></div></div>
        <div class="stat-card success"><div class="stat-info"><h3>المحصل</h3><div class="value" style="font-size:17px">${formatMoney(totalCollected)}</div></div><div class="stat-icon"><i class="fa-solid fa-money-bill-wave"></i></div></div>
        <div class="stat-card danger"><div class="stat-info"><h3>المتبقي</h3><div class="value" style="font-size:17px">${formatMoney(totalRemaining)}</div></div><div class="stat-icon"><i class="fa-solid fa-file-invoice-dollar"></i></div></div>
    `;

    document.getElementById('recent-activities-body').innerHTML = db.activities.slice(0, 6).map(a =>
        `<tr><td><strong>${a.action}</strong></td><td>${a.detail}</td><td>${a.date}</td></tr>`
    ).join('') || '<tr><td colspan="3" style="text-align:center;">لا توجد عمليات</td></tr>';

    const alerts = getSystemAlerts();
    document.getElementById('sidebar-alert-count').textContent = alerts.length;
    const html = (list) => list.map(a => `<div class="alert-item ${a.type}"><i class="fa-solid fa-bell"></i><div class="alert-content"><h4>${a.title}</h4><p>${a.desc}</p></div></div>`).join('') || '<p style="text-align:center;color:var(--text-muted)">لا توجد تنبيهات</p>';
    document.getElementById('dashboard-alerts-list').innerHTML = html(alerts.slice(0, 4));
    document.getElementById('full-alerts-container').innerHTML = html(alerts);
}

function updateAllViews() {
    renderDashboard();
    if (typeof renderLands === 'function') renderLands();
    if (typeof renderClients === 'function') renderClients();
    if (typeof renderOwners === 'function') renderOwners();
    if (typeof renderSales === 'function') renderSales();
    if (typeof renderAccounts === 'function') renderAccounts();
    if (typeof renderArchive === 'function') renderArchive();
}

updateAllViews();
