// ─── Configuration ────────────────────────────────
const API_BASE = '/admin-dashboard/api';

// ─── Navigation ───────────────────────────────────
document.querySelectorAll('.nav-item[data-page]').forEach(item => {
    item.addEventListener('click', (e) => {
        e.preventDefault();
        const page = item.dataset.page;
        
        // Update active states
        document.querySelectorAll('.nav-item').forEach(i => i.classList.remove('active'));
        item.classList.add('active');
        
        // Show page
        document.querySelectorAll('.page').forEach(p => p.classList.remove('active'));
        document.getElementById(`page-${page}`).classList.add('active');
        document.getElementById('page-title').textContent = 
            page.charAt(0).toUpperCase() + page.slice(1);
        
        // Load page data
        if (page === 'users') loadUsers();
        if (page === 'goals') loadGoals();
        if (page === 'finance') loadFinance();
    });
});

// ─── Modal ────────────────────────────────────────
function openModal() {
    document.getElementById('user-modal').classList.add('active');
}

function closeModal() {
    document.getElementById('user-modal').classList.remove('active');
}

// Close modal on outside click
document.getElementById('user-modal').addEventListener('click', (e) => {
    if (e.target.classList.contains('modal')) closeModal();
});

// ─── Load Dashboard Stats ────────────────────────
async function loadStats() {
    try {
        const res = await fetch(`${API_BASE}/stats/`);
        const data = await res.json();
        
        // Update stat cards
        document.getElementById('stat-users').textContent = data.users.total;
        document.getElementById('stat-users-change').textContent = 
            `+${data.users.new_30d} this month`;
        document.getElementById('stat-income').textContent = 
            `$${data.finance.total_income_30d.toFixed(2)}`;
        document.getElementById('stat-goals').textContent = data.goals.total;
        document.getElementById('stat-goals-complete').textContent = 
            `${data.goals.completed} completed`;
        document.getElementById('stat-active').textContent = data.users.active_30d;
        
        // Currency distribution chart
        const chartContainer = document.getElementById('currency-chart');
        chartContainer.innerHTML = '';
        const maxCount = Math.max(...data.currency_distribution.map(c => c.count));
        
        data.currency_distribution.forEach(currency => {
            const bar = document.createElement('div');
            bar.className = 'chart-bar';
            bar.style.height = `${(currency.count / maxCount) * 180}px`;
            
            const label = document.createElement('div');
            label.className = 'chart-bar-label';
            label.textContent = currency.currency;
            
            const value = document.createElement('div');
            value.className = 'chart-bar-value';
            value.textContent = currency.count;
            
            bar.appendChild(value);
            bar.appendChild(label);
            chartContainer.appendChild(bar);
        });
        
        // Load recent activity
        loadRecentActivity();
        
    } catch (err) {
        console.error('Failed to load stats:', err);
    }
}

// ─── Load Recent Activity ────────────────────────
async function loadRecentActivity() {
    try {
        const res = await fetch(`${API_BASE}/users/`);
        const data = await res.json();
        
        const activityList = document.getElementById('activity-list');
        activityList.innerHTML = '';
        
        data.users.slice(0, 5).forEach(user => {
            const item = document.createElement('div');
            item.className = 'activity-item';
            item.innerHTML = `
                <div class="activity-icon">👤</div>
                <div class="activity-details">
                    <div class="activity-title">${user.username} joined</div>
                    <div class="activity-time">${new Date(user.date_joined).toLocaleDateString()}</div>
                </div>
            `;
            activityList.appendChild(item);
        });
    } catch (err) {
        console.error('Failed to load activity:', err);
    }
}

// ─── Load Users ────────────────────────────────────
async function loadUsers() {
    try {
        const res = await fetch(`${API_BASE}/users/`);
        const data = await res.json();
        
        const tbody = document.getElementById('users-tbody');
        tbody.innerHTML = '';
        
        data.users.forEach(user => {
            const tr = document.createElement('tr');
            tr.innerHTML = `
                <td>${user.id}</td>
                <td>${user.username}</td>
                <td>${user.email}</td>
                <td><span class="badge">${user.currency}</span></td>
                <td>$${user.monthly_income.toFixed(2)}</td>
                <td>${new Date(user.date_joined).toLocaleDateString()}</td>
                <td>
                    <span class="status-badge ${user.is_active ? 'active' : 'inactive'}">
                        ${user.is_active ? 'Active' : 'Inactive'}
                    </span>
                </td>
                <td>
                    <button class="btn btn-secondary" onclick="viewUser(${user.id})">View</button>
                </td>
            `;
            tbody.appendChild(tr);
        });
    } catch (err) {
        console.error('Failed to load users:', err);
    }
}

// ─── View User Detail ──────────────────────────────
async function viewUser(userId) {
    try {
        const res = await fetch(`${API_BASE}/user/${userId}/`);
        const data = await res.json();
        
        document.getElementById('modal-user-name').textContent = data.user.username;
        
        const body = document.getElementById('modal-body');
        body.innerHTML = `
            <div class="detail-section">
                <h3>User Info</h3>
                <div class="detail-row">
                    <span class="detail-label">Email</span>
                    <span class="detail-value">${data.user.email}</span>
                </div>
                <div class="detail-row">
                    <span class="detail-label">Joined</span>
                    <span class="detail-value">${new Date(data.user.date_joined).toLocaleDateString()}</span>
                </div>
                <div class="detail-row">
                    <span class="detail-label">Status</span>
                    <span class="detail-value">
                        <span class="status-badge ${data.user.is_active ? 'active' : 'inactive'}">
                            ${data.user.is_active ? 'Active' : 'Inactive'}
                        </span>
                    </span>
                </div>
            </div>
            
            ${data.profile ? `
            <div class="detail-section">
                <h3>Profile</h3>
                <div class="detail-row">
                    <span class="detail-label">Currency</span>
                    <span class="detail-value">${data.profile.currency} (${data.profile.currency_symbol})</span>
                </div>
                <div class="detail-row">
                    <span class="detail-label">Monthly Income</span>
                    <span class="detail-value">${data.profile.currency_symbol}${data.profile.monthly_income.toFixed(2)}</span>
                </div>
                <div class="detail-row">
                    <span class="detail-label">User Type</span>
                    <span class="detail-value">${data.profile.user_type}</span>
                </div>
            </div>
            ` : '<p class="empty">No profile found</p>'}
            
            ${data.goals.length > 0 ? `
            <div class="detail-section">
                <h3>Goals (${data.goals.length})</h3>
                <table class="mini-table">
                    <thead>
                        <tr>
                            <th>Name</th>
                            <th>Target</th>
                            <th>Saved</th>
                            <th>Progress</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${data.goals.map(g => `
                            <tr>
                                <td>${g.name}</td>
                                <td>$${g.target_amount.toFixed(2)}</td>
                                <td>$${g.saved_amount.toFixed(2)}</td>
                                <td>
                                    <div class="progress-bar">
                                        <div class="progress-bar-fill" style="width: ${g.progress_pct}%"></div>
                                    </div>
                                    ${g.progress_pct.toFixed(1)}%
                                </td>
                            </tr>
                        `).join('')}
                    </tbody>
                </table>
            </div>
            ` : ''}
            
            ${data.income_logs.length > 0 ? `
            <div class="detail-section">
                <h3>Recent Income</h3>
                <table class="mini-table">
                    <thead>
                        <tr>
                            <th>Amount</th>
                            <th>Source</th>
                            <th>Date</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${data.income_logs.map(log => `
                            <tr>
                                <td>$${log.amount.toFixed(2)}</td>
                                <td>${log.source || 'N/A'}</td>
                                <td>${new Date(log.created_at).toLocaleDateString()}</td>
                            </tr>
                        `).join('')}
                    </tbody>
                </table>
            </div>
            ` : ''}
        `;
        
        openModal();
    } catch (err) {
        console.error('Failed to load user detail:', err);
        alert('Failed to load user details');
    }
}

// ─── Load Goals ────────────────────────────────────
async function loadGoals() {
    try {
        const res = await fetch(`${API_BASE}/users/`);
        const data = await res.json();
        
        const tbody = document.getElementById('goals-tbody');
        tbody.innerHTML = '';
        
        // Fetch goals for each user (simplified - you'd want a dedicated goals API)
        for (const user of data.users.slice(0, 20)) {
            const userRes = await fetch(`${API_BASE}/user/${user.id}/`);
            const userData = await userRes.json();
            
            if (userData.goals) {
                userData.goals.forEach(goal => {
                    const tr = document.createElement('tr');
                    const status = goal.progress_pct >= 100 ? 'completed' : 'in-progress';
                    tr.innerHTML = `
                        <td>${goal.id}</td>
                        <td>${user.username}</td>
                        <td>${goal.name}</td>
                        <td>$${goal.target_amount.toFixed(2)}</td>
                        <td>$${goal.saved_amount.toFixed(2)}</td>
                        <td>
                            <div class="progress-bar">
                                <div class="progress-bar-fill" style="width: ${goal.progress_pct}%"></div>
                            </div>
                            ${goal.progress_pct.toFixed(1)}%
                        </td>
                        <td>
                            <span class="status-badge ${status}">
                                ${status === 'completed' ? 'Completed' : 'In Progress'}
                            </span>
                        </td>
                    `;
                    tbody.appendChild(tr);
                });
            }
        }
    } catch (err) {
        console.error('Failed to load goals:', err);
    }
}

// ─── Load Finance ──────────────────────────────────
async function loadFinance() {
    try {
        const res = await fetch(`${API_BASE}/stats/`);
        const data = await res.json();
        
        document.getElementById('finance-income').textContent = 
            `$${data.finance.total_income_30d.toFixed(2)}`;
        document.getElementById('finance-expenses').textContent = 
            `$${data.finance.total_expenses_30d.toFixed(2)}`;
        
        // Load recent transactions
        const tbody = document.getElementById('transactions-tbody');
        tbody.innerHTML = '<tr><td colspan="5" class="loading">Loading...</td></tr>';
        
        // Fetch from users and aggregate
        const usersRes = await fetch(`${API_BASE}/users/`);
        const usersData = await usersRes.json();
        
        tbody.innerHTML = '';
        let transactions = [];
        
        for (const user of usersData.users.slice(0, 10)) {
            const userRes = await fetch(`${API_BASE}/user/${user.id}/`);
            const userData = await userRes.json();
            
            if (userData.income_logs) {
                userData.income_logs.forEach(log => {
                    transactions.push({
                        user: user.username,
                        type: 'Income',
                        amount: log.amount,
                        category: log.source || 'General',
                        date: log.created_at,
                    });
                });
            }
            
            if (userData.expenses) {
                userData.expenses.forEach(exp => {
                    transactions.push({
                        user: user.username,
                        type: 'Expense',
                        amount: exp.amount,
                        category: exp.category || 'General',
                        date: exp.created_at,
                    });
                });
            }
        }
        
        // Sort by date
        transactions.sort((a, b) => new Date(b.date) - new Date(a.date));
        
        transactions.slice(0, 20).forEach(t => {
            const tr = document.createElement('tr');
            tr.innerHTML = `
                <td>${t.user}</td>
                <td>
                    <span class="status-badge ${t.type === 'Income' ? 'active' : 'inactive'}">
                        ${t.type}
                    </span>
                </td>
                <td>$${t.amount.toFixed(2)}</td>
                <td>${t.category}</td>
                <td>${new Date(t.date).toLocaleDateString()}</td>
            `;
            tbody.appendChild(tr);
        });
    } catch (err) {
        console.error('Failed to load finance:', err);
    }
}

// ─── User Search ───────────────────────────────────
document.getElementById('user-search')?.addEventListener('input', (e) => {
    const search = e.target.value.toLowerCase();
    const rows = document.querySelectorAll('#users-tbody tr');
    
    rows.forEach(row => {
        const text = row.textContent.toLowerCase();
        row.style.display = text.includes(search) ? '' : 'none';
    });
});

// ─── Initialize ────────────────────────────────────
document.addEventListener('DOMContentLoaded', () => {
    loadStats();
});
