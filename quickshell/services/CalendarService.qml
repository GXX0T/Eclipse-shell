// services/CalendarService.qml
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    property date now: new Date()
    property int viewYear: now.getFullYear()
    property int viewMonth: now.getMonth()
    property int selectedYear: now.getFullYear()
    property int selectedMonth: now.getMonth()
    property int selectedDay: now.getDate()

    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]

    readonly property var weekdayHeaders: ["M", "T", "W", "T", "F", "S", "S"]

    readonly property string monthYearLabel: monthNames[viewMonth] + " " + viewYear

    readonly property bool isCurrentMonthView: viewYear === now.getFullYear() && viewMonth === now.getMonth()

    function prevMonth() {
        if (viewMonth === 0) {
            viewMonth = 11;
            viewYear -= 1;
        } else {
            viewMonth -= 1;
        }
    }

    function nextMonth() {
        if (viewMonth === 11) {
            viewMonth = 0;
            viewYear += 1;
        } else {
            viewMonth += 1;
        }
    }

    function resetToToday() {
        now = new Date();
        viewYear = now.getFullYear();
        viewMonth = now.getMonth();
        selectedYear = viewYear;
        selectedMonth = viewMonth;
        selectedDay = now.getDate();
    }

    function selectCell(cell) {
        viewYear = cell.year;
        viewMonth = cell.month;
        selectedYear = cell.year;
        selectedMonth = cell.month;
        selectedDay = cell.day;
    }

    readonly property var cells: {
        const y = viewYear;
        const m = viewMonth;
        const firstDay = new Date(y, m, 1);
        const startOffset = (firstDay.getDay() + 6) % 7;
        const daysInMonth = new Date(y, m + 1, 0).getDate();
        const prevMonthDays = new Date(y, m, 0).getDate();

        const todayY = now.getFullYear();
        const todayM = now.getMonth();
        const todayD = now.getDate();

        const list = [];
        for (let i = 0; i < 42; ++i) {
            let cy = y;
            let cm = m;
            let cd = 1;
            let inMonth = true;

            if (i < startOffset) {
                inMonth = false;
                cd = prevMonthDays - startOffset + i + 1;
                if (m === 0) { cm = 11; cy = y - 1; } else { cm = m - 1; }
            } else if (i >= startOffset + daysInMonth) {
                inMonth = false;
                cd = i - (startOffset + daysInMonth) + 1;
                if (m === 11) { cm = 0; cy = y + 1; } else { cm = m + 1; }
            } else {
                cd = i - startOffset + 1;
            }

            list.push({
                year: cy,
                month: cm,
                day: cd,
                inMonth: inMonth,
                isToday: (cy === todayY && cm === todayM && cd === todayD),
                isSelected: (cy === selectedYear && cm === selectedMonth && cd === selectedDay)
            });
        }
        return list;
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }
}
