// Small notes list stored in the browser (localStorage).
(function () {
  var KEY = "cloud5-notes";
  var form = document.getElementById("note-form");
  var input = document.getElementById("note-input");
  var list = document.getElementById("notes");

  function load() {
    try { return JSON.parse(localStorage.getItem(KEY)) || []; } catch (e) { return []; }
  }

  function save(notes) {
    try { localStorage.setItem(KEY, JSON.stringify(notes)); } catch (e) { /* storage unavailable */ }
  }

  function render() {
    var notes = load();
    list.textContent = "";
    notes.forEach(function (text, i) {
      var li = document.createElement("li");
      var span = document.createElement("span");
      span.textContent = text;
      var del = document.createElement("button");
      del.type = "button";
      del.textContent = "✕";
      del.setAttribute("aria-label", "Delete note");
      del.addEventListener("click", function () {
        var current = load();
        current.splice(i, 1);
        save(current);
        render();
      });
      li.appendChild(span);
      li.appendChild(del);
      list.appendChild(li);
    });
  }

  form.addEventListener("submit", function (event) {
    event.preventDefault();
    var text = input.value.trim();
    if (!text) return;
    var notes = load();
    notes.push(text);
    save(notes);
    input.value = "";
    render();
  });

  render();
})();
