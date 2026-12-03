// Progressive enhancement for the Archive: filter posts by one tag.
// Without JavaScript the full post list stays visible and the controls stay hidden.
(function () {
  var form = document.getElementById('tag-filter');
  var select = document.getElementById('tag-select');
  var reset = document.getElementById('tag-reset');
  var status = document.getElementById('tag-status');
  if (!form || !select || !reset || !status) return;

  var entries = Array.prototype.slice.call(document.querySelectorAll('.archive-entry'));
  var years = Array.prototype.slice.call(document.querySelectorAll('.archive-year'));

  function tagsOf(entry) {
    try {
      var tags = JSON.parse(entry.getAttribute('data-tags') || '[]');
      return Array.isArray(tags) ? tags.map(String) : [];
    } catch (e) {
      return [];
    }
  }

  function currentTag() {
    var value = new URLSearchParams(window.location.search).get('tag');
    return value === null ? '' : value;
  }

  function hasOption(tag) {
    return Array.prototype.some.call(select.options, function (o) { return o.value === tag; });
  }

  function apply(tag) {
    var shown = 0;
    entries.forEach(function (entry) {
      var visible = tag === '' || tagsOf(entry).indexOf(tag) !== -1;
      entry.hidden = !visible;
      if (visible) shown += 1;
    });
    years.forEach(function (year) {
      var items = Array.prototype.slice.call(year.querySelectorAll('.archive-entry'));
      year.hidden = !items.some(function (entry) { return !entry.hidden; });
    });
    if (tag !== '' && !hasOption(tag)) {
      var option = document.createElement('option');
      option.value = tag;
      option.textContent = tag + ' (0)';
      select.appendChild(option);
    }
    select.value = tag;
    reset.hidden = tag === '';
    status.hidden = false;
    if (tag === '') {
      status.textContent = 'Showing all ' + shown + (shown === 1 ? ' post.' : ' posts.');
    } else if (shown === 0) {
      status.textContent = 'No posts tagged \u201c' + tag + '\u201d yet.';
    } else {
      status.textContent = 'Showing ' + shown + (shown === 1 ? ' post' : ' posts') +
        ' tagged \u201c' + tag + '\u201d.';
    }
  }

  function choose(tag) {
    var url = window.location.pathname;
    if (tag !== '') url += '?tag=' + encodeURIComponent(tag);
    if (window.history && window.history.replaceState) window.history.replaceState(null, '', url);
    apply(tag);
  }

  form.hidden = false;
  form.addEventListener('submit', function (event) { event.preventDefault(); });
  select.addEventListener('change', function () { choose(select.value); });
  reset.addEventListener('click', function () { choose(''); select.focus(); });
  apply(currentTag());
})();
