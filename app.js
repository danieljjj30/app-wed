// app.js (VERSION CON INSCRIPCIÓN POR SECCIÓN Y SIN FILTRO)

// ===============================================
// 0. INICIALIZACIÓN DE ELEMENTOS DOM
// ===============================================
const appHeader = document.getElementById('app-header');
const headerTitle = document.getElementById('header-title');
const backButton = document.getElementById('back-button');
const navItems = document.querySelectorAll('.nav-item');
const fab = document.getElementById('main-fab');
const fabOptions = document.getElementById('fab-options');
const addClassFabOption = document.getElementById('add-class-fab-option');
const addStudentFabOption = document.getElementById('add-student-fab-option');

// FAB de Detalle de Clase y Filtro (Mantenemos la variable aunque ya no se use como filtro)
const sectionFilter = document.getElementById('section-filter'); 

// **ELEMENTOS para Inscripción por Sección**
const enrollSectionSelect = document.getElementById('enroll-section-select');
const enrollBySectionBtn = document.getElementById('enroll-by-section-btn');


// Modales de Clase
const classModal = document.getElementById('class-modal');
const classNameInput = document.getElementById('class-name');
const classCodeInput = document.getElementById('class-code');
const classStartDateInput = document.getElementById('class-start-date');
const classEndDateInput = document.getElementById('class-end-date');
const saveClassBtn = document.getElementById('save-class-btn');
const cancelClassBtn = document.getElementById('cancel-class-btn');

// Modales de Estudiante
const studentModal = document.getElementById('student-modal');
const studentModalTitle = document.getElementById('student-modal-title');
const studentNameInput = document.getElementById('student-name');
const studentSectionInput = document.getElementById('student-section');
const saveStudentBtn = document.getElementById('save-student-btn');
const cancelStudentBtn = document.getElementById('cancel-student-btn');


// ===============================================
// 1. ESTADO GLOBAL
// ===============================================
let currentView = 'dashboard-view';
let previousView = ''; 
let currentClassDetailId = null; 
let editingClassId = null;
let editingStudentId = null;
// Eliminamos currentFilterSection ya que no hay filtro


// ===============================================
// 2. NAVEGACIÓN Y MANEJO DE VISTAS
// ===============================================

function showView(viewId, title = '') {
    // Guarda la vista anterior
    if (currentView !== viewId) {
        previousView = currentView;
    }
    currentView = viewId;

    document.querySelectorAll('.app-view').forEach(view => {
        view.classList.remove('active');
    });
    document.getElementById(viewId).classList.add('active');

    // Manejo de la visibilidad de FAB (solo activo en vistas principales)
    fabOptions.classList.add('hidden'); 
    fab.classList.add('hidden');

    if (viewId === 'dashboard-view' || viewId === 'classes-view' || viewId === 'students-view' || viewId === 'reports-view') {
        fab.classList.remove('hidden');
    } 
    
    // Actualiza el título del header y el botón de regreso
    const defaultTitles = {
        'dashboard-view': 'Portal Inicial', 
        'classes-view': 'Gestión de Clases',
        'students-view': 'Gestión de Estudiantes',
        'reports-view': 'Reportes de Clases'
    };
    
    headerTitle.textContent = title || defaultTitles[viewId] || '';

    if (viewId === 'class-detail-view') {
        backButton.classList.remove('hidden');
        appHeader.style.justifyContent = 'flex-start'; 
        headerTitle.style.paddingRight = '0';
        headerTitle.style.textAlign = 'left';
    } else {
        backButton.classList.add('hidden');
        appHeader.style.justifyContent = 'center';
        headerTitle.style.paddingRight = '24px'; 
        headerTitle.style.textAlign = 'center';
    }

    // Actualiza el estado de la barra de navegación
    navItems.forEach(item => {
        item.classList.remove('active');
        if (viewId === 'class-detail-view' && item.dataset.view === 'classes-view') {
            item.classList.add('active');
        } else if (item.dataset.view === viewId) {
            item.classList.add('active');
        }
    });

    // Lógica de renderizado al cambiar de vista
    if (viewId === 'dashboard-view') {
        renderDashboard();
    } else if (viewId === 'classes-view') {
        renderClassesList();
    } else if (viewId === 'students-view') {
        renderStudentsList();
    } else if (viewId === 'reports-view') {
        renderReportsList();
    }
}

// Event Listeners
navItems.forEach(item => {
    item.addEventListener('click', () => {
        const viewId = item.dataset.view;
        showView(viewId);
    });
});

backButton.addEventListener('click', () => {
    if (currentView === 'class-detail-view') {
        currentClassDetailId = null;
        if(enrollSectionSelect) enrollSectionSelect.value = ''; // Resetear el selector de inscripción
        showView('classes-view');
    } else {
        showView(previousView || 'dashboard-view');
    }
});


// ===============================================
// 3. LÓGICA DE PERSISTENCIA (IndexedDB)
// ===============================================

const DB_NAME = 'ClassManagerDB';
const DB_VERSION = 1;

let dbInstance = null; 

function openDB() {
    return new Promise((resolve, reject) => {
        if (dbInstance) {
            return resolve(dbInstance); 
        }

        const request = indexedDB.open(DB_NAME, DB_VERSION);

        request.onupgradeneeded = (event) => {
            const db = event.target.result;
            // 1. Almacén para Clases (Cursos)
            if (!db.objectStoreNames.contains('classes')) {
                db.createObjectStore('classes', { keyPath: 'id', autoIncrement: true });
            }
            // 2. Almacén para Estudiantes
            if (!db.objectStoreNames.contains('students')) {
                const studentStore = db.createObjectStore('students', { keyPath: 'id', autoIncrement: true });
                studentStore.createIndex('name', 'name', { unique: false });
            }
            // 3. Almacén para Participaciones
            if (!db.objectStoreNames.contains('participations')) {
                const participationStore = db.createObjectStore('participations', { keyPath: 'id', autoIncrement: true });
                participationStore.createIndex('classId', 'classId', { unique: false });
                participationStore.createIndex('studentId', 'studentId', { unique: false });
            }
        };

        request.onsuccess = (event) => {
            dbInstance = event.target.result; 
            resolve(dbInstance);
        };

        request.onerror = (event) => {
            console.error("Database error: " + event.target.errorCode, event.target.error);
            reject(event.target.error);
        };
    });
}

async function transaction(storeName, mode, operation) {
    const db = await openDB();
    return new Promise((resolve, reject) => {
        // Manejar caso donde dbInstance podría ser nulo después de un error crítico de DB
        if (!db) {
            return reject(new Error('Database not initialized or failed to open.'));
        }
        
        const tx = db.transaction(storeName, mode);
        const store = tx.objectStore(storeName);
        
        try {
            const request = operation(store);

            request.onsuccess = () => resolve(request.result);
            request.onerror = () => reject(request.error);

            tx.oncomplete = () => { /* OK */ };
            tx.onerror = () => reject(tx.error);
            tx.onabort = () => reject(new Error('Transaction aborted.'));

        } catch (e) {
            reject(e);
        }
    });
}

function add(storeName, item) {
    return transaction(storeName, 'readwrite', (store) => store.add(item));
}

function put(storeName, item) {
    return transaction(storeName, 'readwrite', (store) => store.put(item));
}

function get(storeName, id) {
    return transaction(storeName, 'readonly', (store) => store.get(id));
}

function remove(storeName, id) {
    return transaction(storeName, 'readwrite', (store) => store.delete(id));
}

function getAll(storeName) {
    return transaction(storeName, 'readonly', (store) => store.getAll());
}


// ===============================================
// 4. LÓGICA DE MODALES Y CRUD DE CLASE/ESTUDIANTE
// ===============================================

// --- Clase Modal (CRUD) ---
function showClassModal(classData = null) {
    editingClassId = classData ? classData.id : null;
    document.getElementById('class-modal-title').textContent = classData ? 'Editar Clase' : 'Añadir Nueva Clase';
    classNameInput.value = classData ? classData.name : '';
    classCodeInput.value = classData ? classData.code : '';
    classStartDateInput.value = classData ? classData.startDate : '';
    classEndDateInput.value = classData ? classData.endDate : '';
    classModal.classList.add('active');
}

function hideClassModal() {
    classModal.classList.remove('active');
    editingClassId = null;
    classNameInput.value = '';
    classCodeInput.value = '';
    classStartDateInput.value = '';
    classEndDateInput.value = '';
}

saveClassBtn.addEventListener('click', async () => {
    const name = classNameInput.value.trim();
    const code = classCodeInput.value.trim();
    const startDate = classStartDateInput.value;
    const endDate = classEndDateInput.value;

    if (!name || !code || !startDate) {
        alert('Por favor, rellena el nombre, código y fecha de inicio de la clase.');
        return;
    }

    const classData = { name, code, startDate, endDate };

    try {
        if (editingClassId) {
            classData.id = editingClassId;
            await put('classes', classData);
        } else {
            await add('classes', classData);
        }

        hideClassModal();
        await renderClassesList();
        await renderDashboard();

    } catch (e) {
        console.error("Error al guardar la clase:", e);
        alert('Ocurrió un error al guardar la clase. Revisa la consola para más detalles.');
    }
});

cancelClassBtn.addEventListener('click', hideClassModal);

// --- Estudiante Modal (CRUD - Simplificado) ---
async function showStudentModal(studentData = null) {
    editingStudentId = studentData ? studentData.id : null;
    studentModalTitle.textContent = studentData ? 'Editar Estudiante' : 'Añadir Nuevo Estudiante';
    studentNameInput.value = studentData ? studentData.name : '';
    studentSectionInput.value = studentData ? (studentData.section || '') : ''; 

    studentModal.classList.add('active');
}

function hideStudentModal() {
    studentModal.classList.remove('active');
    editingStudentId = null;
    studentNameInput.value = '';
    studentSectionInput.value = '';
}

saveStudentBtn.addEventListener('click', async () => {
    const name = studentNameInput.value.trim();
    const section = studentSectionInput.value.trim(); // Se guarda la sección

    if (!name) {
        alert('Por favor, rellena el nombre del estudiante.');
        return;
    }

    let studentData = { name, section };

    try {
        if (editingStudentId) {
            // Mantener las clases inscritas existentes al editar
            const existingStudent = await get('students', editingStudentId);
            studentData.id = editingStudentId;
            studentData.enrolledClasses = existingStudent.enrolledClasses || [];
            await put('students', studentData);
        } else {
            studentData.enrolledClasses = []; // Inicialmente sin clases
            await add('students', studentData);
        }

        hideStudentModal();
        
        // Refrescar vistas
        if (currentView === 'class-detail-view' && currentClassDetailId) {
            await renderClassDetail(currentClassDetailId);
        } else {
            await renderStudentsList();
        }
        await renderDashboard();

    } catch (e) {
        console.error("Error al guardar el estudiante:", e);
        alert('Ocurrió un error al guardar el estudiante. Revisa la consola para más detalles.');
    }
});

cancelStudentBtn.addEventListener('click', hideStudentModal);


// ===============================================
// 5. LÓGICA DE INSCRIPCIÓN POR SECCIÓN
// ===============================================

/**
 * Rellena el selector de inscripción con secciones únicas de todos los estudiantes.
 */
async function populateSectionSelectors() {
    const allStudents = await getAll('students');
    // Obtener secciones únicas y válidas (no vacías)
    const uniqueSections = [...new Set(allStudents.map(s => s.section).filter(Boolean))].sort();

    // 1. Selector de INSCRIPCIÓN
    enrollSectionSelect.innerHTML = '<option value="">-- Seleccione una Sección --</option>';
    uniqueSections.forEach(section => {
        const option = document.createElement('option');
        option.value = section;
        option.textContent = section;
        enrollSectionSelect.appendChild(option);
    });
    
    // El selector de filtro se rellena vacío/oculto para compatibilidad
    sectionFilter.innerHTML = '<option value="">Todas las Secciones</option>';
}

/**
 * Maneja la inscripción de todos los estudiantes de una sección a la clase actual.
 */
async function enrollStudentsBySection() {
    const selectedSection = enrollSectionSelect.value;
    const classId = currentClassDetailId;

    if (!selectedSection || !classId) {
        alert('Por favor, selecciona una sección y asegúrate de estar en una clase válida.');
        return;
    }

    if (!confirm(`¿Estás seguro de que quieres inscribir a TODOS los estudiantes de la sección "${selectedSection}" a la clase actual?`)) {
        return;
    }
    
    try {
        const allStudents = await getAll('students');
        // Filtra los estudiantes que pertenecen a la sección seleccionada
        const studentsToEnroll = allStudents.filter(s => s.section === selectedSection);
        let enrollmentCount = 0;

        for (const student of studentsToEnroll) {
            // Previene añadir la clase si ya está inscrito
            const enrolledClasses = student.enrolledClasses || [];
            if (!enrolledClasses.includes(classId)) {
                enrolledClasses.push(classId);
                student.enrolledClasses = enrolledClasses;
                await put('students', student);
                enrollmentCount++;
            }
        }

        alert(`¡Inscripción exitosa! Se inscribieron ${enrollmentCount} estudiantes nuevos de la sección "${selectedSection}".`);
        
        // Refrescar vistas
        await renderClassDetail(classId);
        await renderDashboard();

    } catch (e) {
        console.error('Error al inscribir estudiantes por sección:', e);
        alert('Ocurrió un error al inscribir a los estudiantes.');
    }
}

// Event Listeners para la nueva funcionalidad
enrollSectionSelect.addEventListener('change', () => {
    // Activa/Desactiva el botón de inscripción si hay una sección seleccionada
    enrollBySectionBtn.disabled = !enrollSectionSelect.value;
});

enrollBySectionBtn.addEventListener('click', enrollStudentsBySection);

// Se elimina el listener del sectionFilter

// ===============================================
// 6. LÓGICA DE VISTAS Y DETALLE
// ===============================================

async function renderDashboard() {
    const classes = await getAll('classes');
    const students = await getAll('students');
    const participations = await getAll('participations');
    
    // Calcula métricas
    const today = new Date().toISOString().split('T')[0];
    const activeClasses = classes.filter(cls => 
        cls.startDate <= today && (!cls.endDate || cls.endDate >= today)
    );

    // Muestra las métricas
    document.getElementById('active-classes-count').textContent = activeClasses.length;
    document.getElementById('total-students-count').textContent = students.length;
    document.getElementById('total-classes-count').textContent = classes.length;
    document.getElementById('total-participations-count').textContent = participations.length;

    // Renderiza la lista de clases activas
    const activeList = document.getElementById('dashboard-active-classes-list');
    activeList.innerHTML = '';
    document.getElementById('dashboard-active-classes-label').textContent = `Clases Activas (${activeClasses.length})`;

    if (activeClasses.length === 0) {
        activeList.innerHTML = '<p class="empty-state">No hay clases activas actualmente.</p>';
        return;
    }

    activeClasses.forEach(cls => {
        const listItem = document.createElement('div');
        listItem.className = 'card list-item class-list-item';
        listItem.dataset.classId = cls.id;
        listItem.onclick = () => viewClassDetail(cls.id);
        
        const enrolledStudents = students.filter(s => s.enrolledClasses && s.enrolledClasses.includes(cls.id)).length;

        listItem.innerHTML = `
            <span class="material-icons list-icon">menu_book</span>
            <div class="list-item-content">
                <h4>${cls.name}</h4>
                <p>${cls.code} | Estudiantes: ${enrolledStudents}</p>
            </div>
            <span class="material-icons list-action-icon">arrow_forward_ios</span>
        `;
        activeList.appendChild(listItem);
    });
}

async function renderClassesList() {
    const classes = await getAll('classes');
    const students = await getAll('students');
    const listContainer = document.getElementById('classes-list');
    listContainer.innerHTML = '';

    if (classes.length === 0) {
        listContainer.innerHTML = '<p class="empty-state">No hay clases registradas.</p>';
        return;
    }

    classes.forEach(cls => {
        const listItem = document.createElement('div');
        listItem.className = 'card list-item class-list-item';
        listItem.dataset.classId = cls.id;
        
        const enrolledStudents = students.filter(s => s.enrolledClasses && s.enrolledClasses.includes(cls.id)).length;
        
        listItem.innerHTML = `
            <span class="material-icons list-icon">menu_book</span>
            <div class="list-item-content" onclick="viewClassDetail(${cls.id})">
                <h4>${cls.name}</h4>
                <p>Código: ${cls.code} | Estudiantes: ${enrolledStudents}</p>
            </div>
            <span class="material-icons edit-icon" onclick="showClassModal(${JSON.stringify(cls).replace(/"/g, '&quot;')})">edit</span>
            <span class="material-icons delete-icon" onclick="deleteClass(${cls.id})">delete</span>
        `;
        listContainer.appendChild(listItem);
    });
}

async function renderStudentsList() {
    const students = await getAll('students');
    const classes = await getAll('classes');
    const listContainer = document.getElementById('students-list');
    listContainer.innerHTML = '';

    if (students.length === 0) {
        listContainer.innerHTML = '<p class="empty-state">No hay estudiantes registrados.</p>';
        return;
    }

    students.forEach(student => {
        const enrolledCount = (student.enrolledClasses || []).length;
        
        const listItem = document.createElement('div');
        listItem.className = 'card list-item student-list-item';
        listItem.dataset.studentId = student.id;
        
        listItem.innerHTML = `
            <span class="material-icons list-icon">person</span>
            <div class="list-item-content">
                <h4>${student.name}</h4>
                <p>Sección: ${student.section || 'N/A'} | Clases Inscritas: ${enrolledCount}</p>
            </div>
            <span class="material-icons edit-icon" onclick="showStudentModal(${JSON.stringify(student).replace(/"/g, '&quot;')})">edit</span>
            <span class="material-icons delete-icon" onclick="deleteStudent(${student.id})">delete</span>
        `;
        listContainer.appendChild(listItem);
    });
}

async function renderReportsList() {
    const classes = await getAll('classes');
    const students = await getAll('students');
    const participations = await getAll('participations');
    const listContainer = document.getElementById('reports-list');
    listContainer.innerHTML = '';

    if (classes.length === 0) {
        listContainer.innerHTML = '<p class="empty-state">No hay clases para generar reportes.</p>';
        return;
    }

    classes.forEach(cls => {
        const enrolledStudents = students.filter(s => s.enrolledClasses && s.enrolledClasses.includes(cls.id));
        const totalParticipations = participations.filter(p => p.classId === cls.id).length;
        
        const listItem = document.createElement('div');
        listItem.className = 'card list-item class-report-item';
        
        listItem.innerHTML = `
            <div class="list-item-content" style="flex-basis: 100%;">
                <h4>${cls.name} (${cls.code})</h4>
                <p>Estudiantes: ${enrolledStudents.length} | Participaciones totales: ${totalParticipations}</p>
                <div class="report-details" style="display: none; padding-top: 10px; border-top: 1px dashed #eee; margin-top: 10px;">
                    </div>
            </div>
            <span class="material-icons expand-icon">expand_more</span>
        `;
        
        const detailsContainer = listItem.querySelector('.report-details');
        const expandIcon = listItem.querySelector('.expand-icon');

        listItem.onclick = async (e) => {
            if (e.target.closest('.list-action-icon')) return;

            const isExpanded = detailsContainer.style.display === 'block';
            detailsContainer.style.display = isExpanded ? 'none' : 'block';
            expandIcon.textContent = isExpanded ? 'expand_more' : 'expand_less';
            
            if (!isExpanded && detailsContainer.innerHTML.trim() === '') {
                detailsContainer.innerHTML = '<h5>Reporte de Participación:</h5>';
                
                if (enrolledStudents.length === 0) {
                    detailsContainer.innerHTML += '<p style="color: gray;">No hay estudiantes inscritos para generar el detalle.</p>';
                    return;
                }

                enrolledStudents.sort((a, b) => {
                    const countA = participations.filter(p => p.classId === cls.id && p.studentId === a.id).length;
                    const countB = participations.filter(p => p.classId === cls.id && p.studentId === b.id).length;
                    return countB - countA; // Ordenar de mayor a menor participación
                }).forEach(student => {
                    const count = participations.filter(p => p.classId === cls.id && p.studentId === student.id).length;
                    detailsContainer.innerHTML += `<p>${student.name} (${student.section || 'N/A'}): **${count} participaciones**</p>`;
                });
            }
        };

        listContainer.appendChild(listItem);
    });
}

// Función que inicia la vista de detalle
async function viewClassDetail(classId) {
    currentClassDetailId = classId;
    const cls = await get('classes', classId);
    
    if (cls) {
        showView('class-detail-view', `${cls.code}: ${cls.name}`);
        document.getElementById('class-detail-title').textContent = cls.name;
        
        // PUEBLA EL SELECTOR DE INSCRIPCIÓN
        await populateSectionSelectors();
        
        await renderClassDetail(classId);
    } else {
        alert('Clase no encontrada.');
        showView('classes-view');
    }
}

// Renderiza la lista de estudiantes para la clase actual (SIN FILTRO)
async function renderClassDetail(classId) {
    const students = await getAll('students');
    const allParticipations = await getAll('participations');
    
    // 1. Estudiantes INSCITOS en la clase actual
    const studentsInClass = students.filter(s => s.enrolledClasses && s.enrolledClasses.includes(classId));
    const listContainer = document.getElementById('class-detail-students-list');
    listContainer.innerHTML = '';

    // 2. Estudiantes a Renderizar (Todos los inscritos, ya no hay filtro)
    const studentsToRender = studentsInClass;

    if (studentsToRender.length === 0) {
        listContainer.innerHTML = `<p class="empty-state">No hay estudiantes inscritos en esta clase.</p>`;
        return;
    }

    // 3. Renderizar la lista
    studentsToRender.forEach((student) => {
        const studentParticipations = allParticipations.filter(p => p.classId === classId && p.studentId === student.id).length;
        
        const listItem = document.createElement('div');
        listItem.className = 'card list-item student-list-item';
        listItem.dataset.studentId = student.id;

        // **AÑADIDO: Click handler para registrar participación al tocar la tarjeta**
        listItem.onclick = () => markParticipation(classId, student.id);

        listItem.innerHTML = `
            <div class="student-number-icon">${studentParticipations}</div>
            <div class="list-item-content">
                <h4>${student.name}</h4>
                <p>Sección: ${student.section || 'N/A'}</p>
            </div>
            <span 
                class="material-icons edit-icon-inline" 
                onclick="showStudentModal(${JSON.stringify(student).replace(/"/g, '&quot;')}); event.stopPropagation();"
                title="Editar Estudiante"
            >
                edit
            </span>
            <span 
                class="material-icons attendance-check" 
                onclick="markParticipation(${classId}, ${student.id}); event.stopPropagation();" 
                title="Registrar Participación"
            >
                check_circle_outline
            </span>
        `;
        listContainer.appendChild(listItem);
    });
}


// ===============================================
// 7. LÓGICA DE ELIMINACIÓN Y PARTICIPACIÓN
// ===============================================

async function deleteClass(classId) {
    if (confirm('¿Estás seguro de que quieres eliminar esta clase? También se eliminarán todas las participaciones asociadas.')) {
        try {
            await remove('classes', classId);
            
            // Eliminar participaciones asociadas
            const allParticipations = await getAll('participations');
            for (const p of allParticipations) {
                if (p.classId === classId) {
                    await remove('participations', p.id);
                }
            }

            // Desinscribir estudiantes de esta clase
            const students = await getAll('students');
            for (const student of students) {
                if (student.enrolledClasses && student.enrolledClasses.includes(classId)) {
                    student.enrolledClasses = student.enrolledClasses.filter(id => id !== classId);
                    await put('students', student);
                }
            }

            await renderClassesList();
            await renderDashboard();
            await renderReportsList();
            alert('Clase eliminada.');

        } catch (e) {
            console.error("Error al eliminar clase:", e);
            alert('Ocurrió un error al eliminar la clase.');
        }
    }
}

async function deleteStudent(studentId) {
    if (confirm('¿Estás seguro de que quieres eliminar a este estudiante? También se eliminarán todas las participaciones asociadas.')) {
        try {
            await remove('students', studentId);
            
            // Eliminar participaciones asociadas
            const allParticipations = await getAll('participations');
            for (const p of allParticipations) {
                if (p.studentId === studentId) {
                    await remove('participations', p.id);
                }
            }

            await renderStudentsList();
            await renderDashboard();
            await renderReportsList();
            alert('Estudiante eliminado y participaciones asociadas eliminadas.');

        } catch (e) {
            console.error("Error al eliminar estudiante:", e);
            alert('Ocurrió un error al eliminar al estudiante.');
        }
    }
}

async function markParticipation(classId, studentId) {
    const participation = {
        classId: classId,
        studentId: studentId,
        date: new Date().toISOString().split('T')[0], // Fecha actual en formato YYYY-MM-DD
        time: new Date().toLocaleTimeString('es-ES', {hour: '2-digit', minute:'2-digit'})
    };
    
    try {
        await add('participations', participation);
        
        // Refrescar lista para ver el contador actualizado
        await renderClassDetail(classId); 
        await renderDashboard();
        
        console.log('Participación registrada');
    } catch (e) {
        console.error('Error al registrar participación:', e);
        alert('Ocurrió un error al registrar la participación.');
    }
}


// ===============================================
// 8. FAB Y FUNCIONES MISCELÁNEAS
// ===============================================

fab.addEventListener('click', () => {
    fabOptions.classList.toggle('hidden');
});

addClassFabOption.addEventListener('click', () => {
    hideStudentModal();
    showClassModal();
    fabOptions.classList.add('hidden');
});

addStudentFabOption.addEventListener('click', () => {
    hideClassModal();
    showStudentModal();
    fabOptions.classList.add('hidden');
});


// Exportar funciones globales para el uso en onclick (HTML)
window.viewClassDetail = viewClassDetail;
window.markParticipation = markParticipation;
window.deleteClass = deleteClass;
window.deleteStudent = deleteStudent;
window.showClassModal = showClassModal;
window.showStudentModal = showStudentModal;


// ===============================================
// 9. INICIALIZACIÓN
// ===============================================

async function initializeApp() {
    try {
        await openDB(); 
        console.log('Base de datos inicializada correctamente.');
        showView('dashboard-view');
    } catch (e) {
        console.error('Fallo en la inicialización de la app y la DB:', e);
        alert('Error crítico al iniciar la base de datos. La aplicación no funcionará correctamente. Por favor, asegúrate de haber eliminado la base de datos antigua en el Inspector de Aplicaciones del navegador.');
    }
}

// Inicializar
initializeApp();