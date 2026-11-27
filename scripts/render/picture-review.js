// The picture review page's behaviour. scripts/lib/picture_review_page.rb
// defines pictureReviewData before this script runs. Every value from the data
// goes into the page through textContent or an attribute, never through
// innerHTML, so an answer with "<" or "&" shows as typed.

const candidateLetters = "abcdefghijklmnopqrstuvwxyz";

// The user's choices: theme slug, then item id, then the pick. Picks in one
// theme are kept when the user switches to another.
const choicesByTheme = {};
let selectedThemeSlug = pictureReviewData.themes[0].slug;

function itemChoice(themeSlug, itemId) {
  choicesByTheme[themeSlug] ??= {};
  return choicesByTheme[themeSlug][itemId] ??= { pickedIndex: 0, dropped: false, comment: "" };
}

function selectedTheme() {
  return pictureReviewData.themes.find(theme => theme.slug === selectedThemeSlug);
}

function element(tagName, className, text) {
  const node = document.createElement(tagName);
  if (className) node.className = className;
  if (text !== undefined) node.textContent = text;
  return node;
}

function renderThemeSelector() {
  const selector = document.getElementById("theme-selector");
  for (const theme of pictureReviewData.themes) {
    const label = element("label", "theme-option");
    const radio = element("input");
    radio.type = "radio";
    radio.name = "theme";
    radio.checked = theme.slug === selectedThemeSlug;
    radio.onchange = () => { selectedThemeSlug = theme.slug; renderItemList(); };
    label.append(radio, " " + theme.name);
    selector.append(label);
  }
}

function renderItemList() {
  const theme = selectedTheme();
  const itemList = document.getElementById("item-list");
  itemList.replaceChildren();
  for (const item of theme.items) {
    const choice = itemChoice(theme.slug, item.id);
    const row = element("div", "item-row" + (choice.dropped ? " item-row-dropped" : ""));

    const label = element("div");
    label.append(element("div", "item-answer", `${item.id}. ${item.answer}`),
                 element("div", "item-chance", `${item.chance}%`));

    const candidateList = element("div", "candidate-list");
    item.candidates.forEach((source, index) => {
      const candidate = element("div", "candidate" + (index === choice.pickedIndex ? " candidate-picked" : ""));
      const image = element("img", "candidate-image");
      image.src = source;
      candidate.append(image, element("span", "candidate-letter", candidateLetters[index]));
      candidate.onclick = () => { choice.pickedIndex = index; renderItemList(); };
      candidateList.append(candidate);
    });

    // The controls sit under the answer and chance, in the row's first column.
    const controls = element("div", "item-controls");
    const dropButton = element("button", "item-drop-button", choice.dropped ? "Keep" : "Drop");
    dropButton.onclick = () => { choice.dropped = !choice.dropped; renderItemList(); };
    const comment = element("input", "item-comment");
    comment.placeholder = "comment";
    comment.value = choice.comment;
    // Only the preview and the text change, so the field keeps its focus.
    comment.oninput = () => { choice.comment = comment.value; renderChoices(); };
    controls.append(dropButton, comment);
    label.append(controls);

    row.append(label, candidateList);
    itemList.append(row);
  }
  renderChoices();
}

function renderChoices() {
  const theme = selectedTheme();
  const keptItems = theme.items.filter(item => !itemChoice(theme.slug, item.id).dropped);

  const grid = document.getElementById("picture-grid");
  grid.replaceChildren(...keptItems.map((item, index) => {
    const cell = element("figure", "picture");
    const image = element("img", "picture-image");
    image.src = item.candidates[itemChoice(theme.slug, item.id).pickedIndex];
    cell.append(image, element("span", "picture-number", String(index + 1)));
    return cell;
  }));

  const count = document.getElementById("preview-count");
  count.textContent = `${keptItems.length} kept of ${pictureReviewData.needed} needed`;
  // Items kept beyond the number needed are spares, so only too few is marked.
  count.className = "preview-count" + (keptItems.length < pictureReviewData.needed ? " preview-count-short" : "");

  const lines = [`Theme: ${theme.name}`];
  for (const item of theme.items) {
    const choice = itemChoice(theme.slug, item.id);
    let line = `${theme.slug}-${item.id} ${item.answer}: ${choice.dropped ? "drop" : candidateLetters[choice.pickedIndex]}`;
    if (choice.comment) line += ` — ${choice.comment}`;
    lines.push(line);
  }
  // textContent sets the read-only box's value and also shows in a DOM dump.
  document.getElementById("choices-text").textContent = lines.join("\n");
}

document.getElementById("copy-button").onclick = async () => {
  const text = document.getElementById("choices-text");
  try {
    await navigator.clipboard.writeText(text.value);
  } catch {
    text.select();
    document.execCommand("copy");
  }
};

renderThemeSelector();
renderItemList();
