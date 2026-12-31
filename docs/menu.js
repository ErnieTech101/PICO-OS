// The menu at the top of every page. To add a manual, add one line to this list.
// Each page shows the menu with <script src="menu.js"></script> right after <body>.
{
  const manuals = [
    ['editor.html', 'The Editor'],
    ['hardware.html', 'Hardware Guide'],
    ['hercules.html', 'Hercules Guide'],
    ['pjl.html', 'PJL Guide'],
    ['rexx.html', 'REXX Guide'],
    ['made.html', 'How It Was Made'],
  ];

  const here = location.pathname.split('/').pop() || 'index.html';
  const link = ([page, name]) => {
    const a = document.createElement('a');
    a.href = page;
    a.textContent = name;
    if (page === here) a.setAttribute('aria-current', 'page');
    return a;
  };

  const label = document.createElement('span');
  label.textContent = 'Manuals:';
  const menu = document.createElement('div');
  menu.className = 'menu';
  menu.setAttribute('role', 'navigation');
  menu.setAttribute('aria-label', 'Website');
  menu.append(
    link(['index.html', 'Home']),
    label,
    ...manuals.map(link),
    link(['https://github.com/ErnieTech101/PICO-OS/releases/latest', 'Download']),
  );
  document.currentScript.after(menu);
}
