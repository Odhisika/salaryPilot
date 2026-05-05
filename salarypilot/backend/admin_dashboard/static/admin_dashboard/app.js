// ─── Configuration ────────────────────────────────
const API_BASE = '/admin-dashboard/api';

// All finance transactions cached for tab filtering
let allTransactions = [];

// Model Configurations
const MODELS = {
    dashboard: { load: loadStats },
    users: {
        endpoint: `${API_BASE}/users/`,
        container: 'users-tbody',
        render: renderUsersTable
    },
    goals: {
        endpoint: `${API_BASE}/goals/`,
        container: 'goals-tbody',
        render: renderGoalsTable
    },
    finance: { load: loadFinance },
    investments: {
        endpoint: `${API_BASE}/investments/`,
        container: 'investments-tbody',
        fields: [
            { name: 'title', label: 'Title', type: 'text' },
            { name: 'category', label: 'Category', type: 'text' },
            { name: 'risk_level', label: 'Risk Level', type: 'select', options: ['very_low','low','medium','high','very_high'] },
            { name: 'expected_return', label: 'Expected Return (%)', type: 'text' },
            { name: 'min_amount', label: 'Min Amount (Local Currency)', type: 'number' },
            { name: 'min_amount_usd', label: 'Min Amount (USD)', type: 'number' },
            { name: 'description', label: 'Description', type: 'textarea' },
            { name: 'how_to_start', label: 'How to Start', type: 'textarea' },
            { name: 'order', label: 'Display Order', type: 'number' },
            { name: 'is_active', label: 'Active', type: 'checkbox' }
        ],
        render: renderInvestmentRow
    },
    business: {
        endpoint: `${API_BASE}/business-paths/`,
        container: 'business-tbody',
        fields: [
            { name: 'title', label: 'Title', type: 'text' },
            { name: 'category', label: 'Category', type: 'text' },
            { name: 'min_capital_usd', label: 'Min Capital (USD)', type: 'number' },
            { name: 'max_capital_usd', label: 'Max Capital (USD)', type: 'number' },
            { name: 'expected_income', label: 'Expected Income', type: 'text' },
            { name: 'description', label: 'Description', type: 'textarea' },
            { name: 'order', label: 'Display Order', type: 'number' },
            { name: 'is_active', label: 'Active', type: 'checkbox' }
        ],
        render: renderBusinessRow
    },
    lessons: {
        endpoint: `${API_BASE}/lessons/`,
        container: 'lessons-tbody',
        fields: [
            { name: 'title', label: 'Title', type: 'text' },
            { name: 'category', label: 'Category', type: 'select', options: ['budgeting','saving','investing','business','debt','mindset'] },
            { name: 'summary', label: 'Summary (short)', type: 'textarea' },
            { name: 'content', label: 'Full Content', type: 'textarea' },
            { name: 'action_step', label: 'Action Step', type: 'text' },
            { name: 'read_time', label: 'Read Time (minutes)', type: 'number' },
            { name: 'order', label: 'Display Order', type: 'number' },
            { name: 'is_active', label: 'Active', type: 'checkbox' }
        ],
        render: renderLessonRow
    },
    messages: {
        endpoint: `${API_BASE}/messages/`,
        container: 'messages-tbody',
        fields: [
            { name: 'message', label: 'Message Text', type: 'textarea' },
            { name: 'is_active', label: 'Is Active', type: 'checkbox' }
        ],
        render: renderMessageRow
    },
    chats: {
        endpoint: `${API_BASE}/chats/`,
        container: 'chats-tbody',
        render: renderChatRow
    }
};

// ─── Navigation ───────────────────────────────────
const sidebar = document.getElementById('sidebar');
const overlay = document.getElementById('sidebar-overlay');
const menuToggle = document.getElementById('menu-toggle');

function toggleMobileMenu() {
    sidebar.classList.toggle('active');
    overlay.classList.toggle('active');
}

menuToggle?.addEventListener('click', toggleMobileMenu);
overlay?.addEventListener('click', toggleMobileMenu);

document.querySelectorAll('.nav-item[data-page]').forEach(item => {
    item.addEventListener('click', (e) => {
        e.preventDefault();
        const page = item.dataset.page;
        if (sidebar.classList.contains('active')) toggleMobileMenu();

        document.querySelectorAll('.nav-item').forEach(i => i.classList.remove('active'));
        item.classList.add('active');

        document.querySelectorAll('.page').forEach(p => p.classList.remove('active'));
        const pageEl = document.getElementById(`page-${page}`);
        if (pageEl) pageEl.classList.add('active');
        document.getElementById('page-title').textContent = item.textContent.trim();

        loadPageData(page);
    });
});

async function loadPageData(page) {
    const config = MODELS[page];
    if (!config) return;
    if (config.load) {
        config.load();
    } else {
        fetchModelList(page);
    }
}

// ─── Generic List Fetcher ──────────────────────────
async function fetchModelList(modelName) {
    const config = MODELS[modelName];
    showSkeleton(config.container, 5);
    try {
        const res = await fetch(config.endpoint);
        const data = await res.json();
        const items = data.items || data.users || data.goals || data.transactions || [];

        const tbody = document.getElementById(config.container);
        if (!tbody) return;
        tbody.innerHTML = '';

        if (!items.length) {
            tbody.innerHTML = '<tr><td colspan="10" class="empty">No data found</td></tr>';
            return;
        }

        items.forEach(item => {
            const tr = document.createElement('tr');
            tr.innerHTML = config.render(item);
            tbody.appendChild(tr);
        });
    } catch (err) {
        console.error(`Failed to load ${modelName}:`, err);
        const tbody = document.getElementById(config.container);
        if (tbody) tbody.innerHTML = '<tr><td colspan="10" class="empty error-text">Failed to load data</td></tr>';
    }
}

// ─── Row Renderers ──────────────────────────────────

function renderUsersTable(user) {
    const statusClass = user.is_active ? (user.is_recent_active ? 'active' : 'warning') : 'inactive';
    const statusText = user.is_active ? (user.is_recent_active ? 'Active' : 'Inactive (No Logs)') : 'Disabled';
    
    return `
        <td>${user.id}</td>
        <td><strong>${user.username}</strong></td>
        <td>${user.email}</td>
        <td><span class="badge">${user.currency}</span></td>
        <td>${user.monthly_income.toLocaleString()}</td>
        <td>${new Date(user.date_joined).toLocaleDateString()}</td>
        <td><span class="status-badge ${statusClass}">${statusText}</span></td>
        <td class="actions"><button class="btn btn-sm btn-secondary" onclick="viewUser(${user.id})">Profile</button></td>
    `;
}

function renderGoalsTable(goal) {
    const pct = goal.progress_pct;
    return `
        <td>${goal.id}</td>
        <td>${goal.username}</td>
        <td><strong>${goal.name}</strong></td>
        <td>${goal.currency_symbol}${goal.target_amount.toLocaleString()}</td>
        <td>${goal.currency_symbol}${goal.saved_amount.toLocaleString()}</td>
        <td>
            <div class="progress-wrap">
                <div class="progress-bar-bg"><div class="progress-bar-fill" style="width:${Math.min(pct,100)}%"></div></div>
                <strong>${pct}%</strong>
            </div>
        </td>
        <td><span class="status-badge ${pct >= 100 ? 'active' : 'info'}">${pct >= 100 ? 'Completed' : 'In Progress'}</span></td>
    `;
}

function renderInvestmentRow(item) {
    const riskColor = { very_low:'info', low:'active', medium:'warning', high:'danger', very_high:'danger' }[item.risk_level] || 'info';
    return `
        <td><strong>${item.title}</strong></td>
        <td>${item.category}</td>
        <td><span class="status-badge ${riskColor}">${item.risk_level?.replace('_',' ')}</span></td>
        <td>${item.expected_return}</td>
        <td>$${(item.min_amount_usd || 0).toLocaleString()}</td>
        <td><span class="status-badge ${item.is_active ? 'active' : 'inactive'}">${item.is_active ? 'Yes' : 'No'}</span></td>
        <td class="actions">
            <button class="btn btn-icon" onclick="openEditor('investments', ${item.id})" title="Edit">✏️</button>
            <button class="btn btn-icon btn-danger" onclick="deleteModel('investments', ${item.id})" title="Delete">🗑️</button>
        </td>
    `;
}

function renderBusinessRow(item) {
    return `
        <td><strong>${item.title}</strong></td>
        <td>${item.category}</td>
        <td>$${(item.min_capital_usd||0).toLocaleString()} – $${(item.max_capital_usd||0).toLocaleString()}</td>
        <td>${item.expected_income || '–'}</td>
        <td><span class="status-badge ${item.is_active ? 'active' : 'inactive'}">${item.is_active ? 'Yes' : 'No'}</span></td>
        <td class="actions">
            <button class="btn btn-icon" onclick="openEditor('business', ${item.id})" title="Edit">✏️</button>
            <button class="btn btn-icon btn-danger" onclick="deleteModel('business', ${item.id})" title="Delete">🗑️</button>
        </td>
    `;
}

function renderLessonRow(item) {
    return `
        <td><strong>${item.title}</strong></td>
        <td><span class="badge">${item.category}</span></td>
        <td class="text-truncate">${item.summary || '–'}</td>
        <td>${item.read_time} min</td>
        <td>${item.order}</td>
        <td><span class="status-badge ${item.is_active ? 'active' : 'inactive'}">${item.is_active ? 'Yes' : 'No'}</span></td>
        <td class="actions">
            <button class="btn btn-icon" onclick="openEditor('lessons', ${item.id})" title="Edit">✏️</button>
            <button class="btn btn-icon btn-danger" onclick="deleteModel('lessons', ${item.id})" title="Delete">🗑️</button>
        </td>
    `;
}

function renderMessageRow(item) {
    return `
        <td class="text-truncate" style="max-width:400px">${item.message}</td>
        <td><span class="status-badge ${item.is_active ? 'active' : 'inactive'}">${item.is_active ? 'Active' : 'Inactive'}</span></td>
        <td>${new Date(item.created_at).toLocaleDateString()}</td>
        <td class="actions">
            <button class="btn btn-icon" onclick="openEditor('messages', ${item.id})" title="Edit">✏️</button>
            <button class="btn btn-icon btn-danger" onclick="deleteModel('messages', ${item.id})" title="Delete">🗑️</button>
        </td>
    `;
}

function renderChatRow(item) {
    const isUser = item.role === 'user';
    return `
        <td><strong>${item.username}</strong></td>
        <td><span class="status-badge ${isUser ? 'info' : 'active'}">${item.role}</span></td>
        <td class="text-truncate" style="max-width:500px;white-space:normal">${item.content}</td>
        <td>${new Date(item.created_at).toLocaleString()}</td>
    `;
}

// ─── Finance Page ────────────────────────────────────
async function loadFinance() {
    showSkeleton('transactions-tbody', 6);
    try {
        // Load stats for the finance summary cards
        const [statsRes, txRes] = await Promise.all([
            fetch(`${API_BASE}/stats/`),
            fetch(`${API_BASE}/transactions/`)
        ]);
        const stats = await statsRes.json();
        const txData = await txRes.json();

        // Populate summary cards
        const income = stats.finance?.total_income_30d || 0;
        const expenses = stats.finance?.total_expenses_30d || 0;
        const net = income - expenses;

        document.getElementById('finance-income').textContent = formatCurrency(income);
        document.getElementById('finance-expenses').textContent = formatCurrency(expenses);
        document.getElementById('finance-net').textContent = formatCurrency(net);
        document.getElementById('finance-net').style.color = net >= 0 ? 'var(--accent)' : 'var(--danger)';

        // Cache transactions and render
        allTransactions = txData.transactions || [];
        // Use 30d count from stats if available, else fall back to loaded list length
        const txCount = stats.finance?.tx_count_30d ?? allTransactions.length;
        document.getElementById('finance-tx-count').textContent = txCount.toLocaleString();
        
        renderTransactions(allTransactions);
        renderFinanceTrend(allTransactions);

    } catch (err) {
        console.error('Failed to load finance:', err);
        document.getElementById('transactions-tbody').innerHTML =
            '<tr><td colspan="5" class="empty error-text">Failed to load transactions</td></tr>';
    }
}

function renderTransactions(list) {
    const tbody = document.getElementById('transactions-tbody');
    tbody.innerHTML = '';
    if (!list.length) {
        tbody.innerHTML = '<tr><td colspan="5" class="empty">No transactions found</td></tr>';
        return;
    }
    list.forEach(t => {
        const tr = document.createElement('tr');
        const isIncome = t.type === 'Income';
        tr.innerHTML = `
            <td><strong>${t.user}</strong></td>
            <td><span class="status-badge ${isIncome ? 'active' : 'inactive'}">${t.type}</span></td>
            <td style="color:${isIncome ? 'var(--accent)' : 'var(--danger)'}; font-weight:700">
                ${isIncome ? '+' : '-'}${t.currency_symbol}${t.amount.toLocaleString()}
            </td>
            <td>${t.category}</td>
            <td>${new Date(t.date).toLocaleDateString()}</td>
        `;
        tbody.appendChild(tr);
    });
}

function filterFinance(type, btn) {
    document.querySelectorAll('#finance-tabs .tab-btn').forEach(b => b.classList.remove('active'));
    btn.classList.add('active');
    const filtered = type === 'all' ? allTransactions : allTransactions.filter(t => t.type === type);
    renderTransactions(filtered);
}

function renderFinanceTrend(list) {
    const chart = document.getElementById('finance-trend-chart');
    if (!chart) return;
    chart.innerHTML = '';
    
    // Group by date (last 14 days for better visibility)
    const days = {};
    const now = new Date();
    for (let i = 13; i >= 0; i--) {
        const d = new Date(now);
        d.setDate(d.getDate() - i);
        const ds = d.toISOString().split('T')[0];
        days[ds] = 0;
    }
    
    list.forEach(t => {
        const ds = t.date.split('T')[0];
        if (days[ds] !== undefined) {
            days[ds] += Math.abs(t.amount);
        }
    });
    
    const maxVal = Math.max(...Object.values(days), 1);
    
    Object.entries(days).forEach(([date, val]) => {
        const bar = document.createElement('div');
        bar.className = 'chart-bar';
        const height = (val / maxVal) * 180;
        bar.style.height = `${Math.max(height, 4)}px`;
        bar.title = `${date}: $${val.toLocaleString()}`;
        
        const label = document.createElement('div');
        label.className = 'chart-bar-label';
        label.textContent = date.split('-')[2] + '/' + date.split('-')[1];
        
        bar.appendChild(label);
        chart.appendChild(bar);
    });
}

function formatCurrency(amount) {
    return '$' + parseFloat(amount).toLocaleString(undefined, { minimumFractionDigits: 2, maximumFractionDigits: 2 });
}

// ─── User Profile Detail ──────────────────────────
async function viewUser(userId) {
    try {
        const res = await fetch(`${API_BASE}/user/${userId}/`);
        const data = await res.json();

        const modal = document.getElementById('editor-modal');
        const title = document.getElementById('editor-title');
        const body = document.getElementById('editor-body');
        const footer = document.querySelector('#editor-modal .modal-footer');

        title.textContent = `User Profile: ${data.user.username}`;
        
        // Add delete button to header if not already there
        const header = document.querySelector('#editor-modal .modal-header');
        let deleteBtn = header.querySelector('.btn-delete-profile');
        if (!deleteBtn) {
            deleteBtn = document.createElement('button');
            deleteBtn.className = 'btn btn-sm btn-danger btn-delete-profile';
            deleteBtn.style.marginRight = '40px';
            deleteBtn.innerHTML = '🗑️ Delete User';
            header.insertBefore(deleteBtn, header.querySelector('.modal-close'));
        }
        deleteBtn.onclick = () => deleteUser(userId);

        footer.style.display = 'none';
        modal.classList.add('active');

        const lastLogin = data.user.last_login ? new Date(data.user.last_login).toLocaleString() : 'Never';

        body.innerHTML = `
            <div class="profile-grid">
                <div class="profile-section">
                    <h4 class="profile-section-title">Account Details</h4>
                    <div class="profile-field"><span>Email</span><strong>${data.user.email}</strong></div>
                    <div class="profile-field"><span>Joined</span><strong>${new Date(data.user.date_joined).toLocaleDateString()}</strong></div>
                    <div class="profile-field"><span>Last Login</span><strong>${lastLogin}</strong></div>
                    <div class="profile-field"><span>Status</span><span class="status-badge ${data.user.is_active ? 'active' : 'inactive'}">${data.user.is_active ? 'Active' : 'Disabled'}</span></div>
                </div>
                ${data.profile ? `
                <div class="profile-section">
                    <h4 class="profile-section-title">Financial Profile</h4>
                    <div class="profile-field"><span>Currency</span><strong>${data.profile.currency}</strong></div>
                    <div class="profile-field"><span>Monthly Income</span><strong>${data.profile.currency_symbol}${data.profile.monthly_income.toLocaleString()}</strong></div>
                    <div class="profile-field"><span>User Type</span><strong>${data.profile.user_type}</strong></div>
                    <div class="profile-field"><span>Country</span><strong>${data.profile.country}</strong></div>
                </div>` : ''}
            </div>

            <div class="profile-tabs" style="margin-top:20px;">
                <div style="display:flex; gap:10px; border-bottom:1px solid var(--border); margin-bottom:15px;">
                    <button class="profile-tab-btn active" onclick="switchProfileTab('goals', this)">Goals</button>
                    <button class="profile-tab-btn" onclick="switchProfileTab('income', this)">Income Logs</button>
                    <button class="profile-tab-btn" onclick="switchProfileTab('expenses', this)">Expenses</button>
                </div>
                
                <div id="profile-tab-goals" class="profile-tab-content active">
                    ${data.goals.length > 0 ? `
                        <div class="mini-table-wrap">
                            <table class="data-table mini-table">
                                <thead><tr><th>Name</th><th>Target</th><th>Progress</th></tr></thead>
                                <tbody>
                                    ${data.goals.map(g => `
                                    <tr>
                                        <td>${g.name}</td>
                                        <td>$${parseFloat(g.target_amount).toLocaleString()}</td>
                                        <td>${g.progress_pct}%</td>
                                    </tr>`).join('')}
                                </tbody>
                            </table>
                        </div>` : '<p class="empty">No goals set yet.</p>'}
                </div>

                <div id="profile-tab-income" class="profile-tab-content">
                    ${data.income_logs.length > 0 ? `
                        <div class="mini-table-wrap">
                            <table class="data-table mini-table">
                                <thead><tr><th>Source</th><th>Amount</th><th>Date</th></tr></thead>
                                <tbody>
                                    ${data.income_logs.map(log => `
                                    <tr>
                                        <td>${log.source || 'General'}</td>
                                        <td class="active-text">+$${parseFloat(log.amount).toLocaleString()}</td>
                                        <td>${new Date(log.created_at).toLocaleDateString()}</td>
                                    </tr>`).join('')}
                                </tbody>
                            </table>
                        </div>` : '<p class="empty">No income logs found.</p>'}
                </div>

                <div id="profile-tab-expenses" class="profile-tab-content">
                    ${data.expenses.length > 0 ? `
                        <div class="mini-table-wrap">
                            <table class="data-table mini-table">
                                <thead><tr><th>Category</th><th>Amount</th><th>Date</th></tr></thead>
                                <tbody>
                                    ${data.expenses.map(exp => `
                                    <tr>
                                        <td>${exp.category}</td>
                                        <td class="danger-text">-$${parseFloat(exp.amount).toLocaleString()}</td>
                                        <td>${new Date(exp.created_at).toLocaleDateString()}</td>
                                    </tr>`).join('')}
                                </tbody>
                            </table>
                        </div>` : '<p class="empty">No expenses recorded yet.</p>'}
                </div>
            </div>
        `;

        modal.classList.add('active');
    } catch (err) {
        console.error('Failed to load user detail:', err);
    }
}

function switchProfileTab(tab, btn) {
    document.querySelectorAll('.profile-tab-content').forEach(c => c.classList.remove('active'));
    document.querySelectorAll('.profile-tab-btn').forEach(b => b.classList.remove('active'));
    
    document.getElementById(`profile-tab-${tab}`).classList.add('active');
    if (btn) btn.classList.add('active');
    else {
        // Fallback to finding the button by text if btn not passed
        document.querySelectorAll('.profile-tab-btn').forEach(b => {
            if (b.textContent.toLowerCase().includes(tab)) b.classList.add('active');
        });
    }
}

// ─── Editor Modal ──────────────────────────────────
let currentModel = null;
let currentId = null;

async function openEditor(modelName, id = null) {
    currentModel = modelName;
    currentId = id;
    const config = MODELS[modelName];
    const modal = document.getElementById('editor-modal');
    const title = document.getElementById('editor-title');
    const body = document.getElementById('editor-body');
    const footer = document.querySelector('#editor-modal .modal-footer');

    const label = modelName.charAt(0).toUpperCase() + modelName.slice(1, -1);
    title.textContent = id ? `Edit ${label}` : `New ${label}`;
    body.innerHTML = '<div class="form-loading">Loading…</div>';
    footer.style.display = 'flex';
    modal.classList.add('active');

    let itemData = {};
    if (id) {
        try {
            const res = await fetch(`${config.endpoint}${id}/`);
            itemData = await res.json();
        } catch (e) {}
    }

    body.innerHTML = '';
    config.fields.forEach(field => {
        const div = document.createElement('div');
        div.className = 'form-group';
        const value = itemData[field.name] !== undefined ? itemData[field.name] : '';

        let inputHtml = '';
        if (field.type === 'textarea') {
            inputHtml = `<textarea name="${field.name}" class="form-control" rows="4">${value}</textarea>`;
        } else if (field.type === 'select') {
            inputHtml = `<select name="${field.name}" class="form-control">
                ${field.options.map(opt => `<option value="${opt}" ${value === opt ? 'selected' : ''}>${opt.replace(/_/g,' ')}</option>`).join('')}
            </select>`;
        } else if (field.type === 'checkbox') {
            inputHtml = `<label class="checkbox-label"><input type="checkbox" name="${field.name}" ${value ? 'checked' : ''}> <span>${field.label}</span></label>`;
        } else {
            inputHtml = `<input type="${field.type}" name="${field.name}" value="${value}" class="form-control">`;
        }

        div.innerHTML = field.type !== 'checkbox'
            ? `<label class="form-label">${field.label}</label>${inputHtml}`
            : inputHtml;
        body.appendChild(div);
    });
}

function closeEditor() {
    document.getElementById('editor-modal').classList.remove('active');
    document.querySelector('#editor-modal .modal-header .btn-delete-profile')?.remove();
}

async function deleteUser(userId) {
    if (!confirm('Are you sure you want to delete this user? This will remove all their financial data, goals, and logs. This cannot be undone.')) return;
    try {
        const res = await fetch(`${API_BASE}/user/${userId}/`, { 
            method: 'DELETE',
            headers: {
                'X-CSRFToken': getCookie('csrftoken') || ''
            }
        });
        if (res.ok) {
            showToast('🗑️ User Deleted', 'The account has been permanently removed.');
            closeEditor();
            fetchModelList('users');
        } else {
            const data = await res.json();
            showToast('❌ Error', data.error || 'Failed to delete user.', 'danger');
        }
    } catch (err) {
        showToast('❌ Error', 'Something went wrong.', 'danger');
    }
}

async function handleEditorSubmit(e) {
    e.preventDefault();
    const config = MODELS[currentModel];
    const form = e.target;
    const data = {};

    config.fields.forEach(field => {
        const el = form.elements[field.name];
        if (!el) return;
        if (field.type === 'checkbox') {
            data[field.name] = el.checked;
        } else if (field.type === 'number') {
            data[field.name] = parseFloat(el.value) || 0;
        } else {
            data[field.name] = el.value;
        }
    });

    const method = currentId ? 'PUT' : 'POST';
    const url = currentId ? `${config.endpoint}${currentId}/` : config.endpoint;

    try {
        const res = await fetch(url, {
            method,
            headers: { 
                'Content-Type': 'application/json',
                'X-CSRFToken': getCookie('csrftoken') || ''
            },
            body: JSON.stringify(data)
        });
        if (res.ok) {
            showToast('✅ Success', 'Changes saved successfully.');
            closeEditor();
            fetchModelList(currentModel);
        } else {
            const err = await res.json().catch(() => ({}));
            showToast('❌ Error', JSON.stringify(err), 'danger');
        }
    } catch (err) {
        showToast('❌ Error', 'Failed to save changes.', 'danger');
    }
}

function getCookie(name) {
    let cookieValue = null;
    if (document.cookie && document.cookie !== '') {
        const cookies = document.cookie.split(';');
        for (let i = 0; i < cookies.length; i++) {
            const cookie = cookies[i].trim();
            if (cookie.substring(0, name.length + 1) === (name + '=')) {
                cookieValue = decodeURIComponent(cookie.substring(name.length + 1));
                break;
            }
        }
    }
    return cookieValue;
}

async function deleteModel(modelName, id) {
    if (!confirm('Delete this item? This cannot be undone.')) return;
    const config = MODELS[modelName];
    try {
        const res = await fetch(`${config.endpoint}${id}/`, { 
            method: 'DELETE',
            headers: {
                'X-CSRFToken': getCookie('csrftoken') || ''
            }
        });
        if (res.ok) {
            showToast('🗑️ Deleted', 'Item removed successfully.');
            fetchModelList(modelName);
        } else {
            const errText = await res.text();
            console.error("Delete failed:", errText);
            showToast('❌ Error', `Failed to delete (HTTP ${res.status})`, 'danger');
        }
    } catch (err) {
        console.error(err);
        showToast('❌ Error', 'Failed to communicate with server.', 'danger');
    }
}

// ─── Table Search Filter ──────────────────────────
function filterTable(tbodyId, query) {
    const tbody = document.getElementById(tbodyId);
    if (!tbody) return;
    const rows = tbody.querySelectorAll('tr');
    const q = query.toLowerCase();
    rows.forEach(row => {
        row.style.display = row.textContent.toLowerCase().includes(q) ? '' : 'none';
    });
}

// ─── Toast System ──────────────────────────────────
function showToast(title, message, type = 'success') {
    const toast = document.createElement('div');
    toast.className = `toast toast-${type}`;
    toast.innerHTML = `<strong>${title}</strong><br><small>${message}</small>`;
    document.body.appendChild(toast);
    requestAnimationFrame(() => toast.classList.add('visible'));
    setTimeout(() => {
        toast.classList.remove('visible');
        setTimeout(() => toast.remove(), 400);
    }, 3500);
}

// ─── Dashboard Stats ─────────────────────────────
async function loadStats() {
    try {
        const res = await fetch(`${API_BASE}/stats/`);
        const data = await res.json();

        document.getElementById('stat-users').textContent = data.users.total.toLocaleString();
        document.getElementById('stat-users-change').textContent = `+${data.users.new_30d} this month`;
        document.getElementById('stat-income').textContent = formatCurrency(data.finance.total_income_30d);
        document.getElementById('stat-goals').textContent = data.goals.total;
        document.getElementById('stat-goals-complete').textContent = `${data.goals.completed} completed`;
        document.getElementById('stat-active').textContent = data.users.active_30d;

        const chartContainer = document.getElementById('currency-chart');
        chartContainer.innerHTML = '';
        const maxCount = Math.max(...data.currency_distribution.map(c => c.count), 1);

        data.currency_distribution.forEach(currency => {
            const bar = document.createElement('div');
            bar.className = 'chart-bar';
            const height = (currency.count / maxCount) * 200;
            bar.style.height = `${Math.max(height, 10)}px`;
            bar.title = `${currency.currency}: ${currency.count}`;

            const label = document.createElement('div');
            label.className = 'chart-bar-label';
            label.textContent = currency.currency;

            bar.appendChild(label);
            chartContainer.appendChild(bar);
        });

        loadRecentActivity();
    } catch (err) {
        console.error('Failed to load stats:', err);
    }
}

async function loadRecentActivity() {
    try {
        const res = await fetch(`${API_BASE}/users/`);
        const data = await res.json();
        const activityList = document.getElementById('activity-list');
        activityList.innerHTML = '';

        (data.users || []).slice(0, 8).forEach(user => {
            const item = document.createElement('div');
            item.className = 'activity-item';
            item.innerHTML = `
                <div class="activity-icon">👤</div>
                <div class="activity-details">
                    <div class="activity-title"><strong>${user.username}</strong> joined</div>
                    <div class="activity-time">${new Date(user.date_joined).toLocaleDateString()}</div>
                </div>
            `;
            activityList.appendChild(item);
        });
    } catch (err) {
        console.error('Failed to load activity:', err);
    }
}

// ─── Skeleton Loader ───────────────────────────────
function showSkeleton(containerId, count = 5) {
    const container = document.getElementById(containerId);
    if (!container) return;
    container.innerHTML = Array(count).fill(0).map(() => `
        <tr class="skeleton-row">
            <td colspan="10"><div class="skeleton" style="height:40px;border-radius:8px"></div></td>
        </tr>
    `).join('');
}

// ─── Initialize ─────────────────────────────────────
document.addEventListener('DOMContentLoaded', () => {
    loadStats();
});
