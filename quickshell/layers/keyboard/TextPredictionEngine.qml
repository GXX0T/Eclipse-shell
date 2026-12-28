// layers/keyboard/TextPredictionEngine.qml
import Quickshell
import Quickshell.Io
import QtQuick

Item {
    id: engine
    visible: false

    property string langCode: "en"
    property string currentWord: ""
    property var sentenceWords: []

    property var suggestions: []
    property string autoCorrectCandidate: ""

    property var userUnigrams: ({})
    property var userBigrams: ({})
    property var userTrigrams: ({})
    property var userContext: ({})
    property bool _dirty: false

    // Debounce timer for updateSuggestions to avoid jank during fast typing
    property bool _suggestionsDirty: false

    readonly property string dictUrl: Qt.resolvedUrl("user_dict.json").toString()
    readonly property string dictPath: dictUrl.indexOf("file://") === 0 ? dictUrl.slice(7) : dictUrl

    readonly property var baseEnWords: [
        "the", "be", "to", "of", "and", "a", "in", "that", "have", "i",
        "it", "for", "not", "on", "with", "he", "as", "you", "do", "at",
        "this", "but", "his", "by", "from", "they", "we", "say", "her", "she",
        "or", "an", "will", "my", "one", "all", "would", "there", "their", "what",
        "so", "up", "out", "if", "about", "who", "get", "which", "go", "me",
        "when", "make", "can", "like", "time", "no", "just", "him", "know", "take",
        "people", "into", "year", "your", "good", "some", "could", "them", "see", "other",
        "than", "then", "now", "look", "only", "come", "its", "over", "think", "also",
        "back", "after", "use", "two", "how", "our", "work", "first", "well", "way",
        "even", "new", "want", "because", "any", "these", "give", "day", "most", "us",
        "hello", "hey", "hi", "thanks", "thank", "please", "sorry", "okay", "ok", "yes",
        "yeah", "nah", "sure", "maybe", "really", "actually", "literally", "basically",
        "probably", "definitely", "awesome", "great", "nice", "cool", "love", "hate",
        "need", "help", "right", "left", "today", "tomorrow", "yesterday", "tonight",
        "morning", "night", "week", "month", "home", "school", "game", "play", "music",
        "phone", "keyboard", "screen", "window", "hyprland", "quickshell", "linux", "arch"
    ]

    readonly property var baseEnBigrams: ({
        "i": ["am", "have", "think", "want", "need", "know", "like", "love", "can", "will"],
        "how": ["are", "is", "to", "do", "much", "many"],
        "are": ["you", "we", "they", "the"],
        "thank": ["you", "god", "goodness"],
        "thanks": ["for", "a", "so"],
        "what": ["is", "are", "do", "you", "the"],
        "do": ["you", "not", "it", "this"],
        "can": ["you", "i", "we", "be"],
        "in": ["the", "a", "my", "this"],
        "to": ["the", "be", "do", "go", "get", "make"],
        "for": ["the", "you", "me", "a", "this"],
        "hello": ["there", "how", "everyone"],
        "hey": ["there", "how", "what"],
        "hi": ["there", "how", "everyone"]
    })

    readonly property var baseEnTrigrams: ({
        "how are": ["you", "they", "we"],
        "what are": ["you", "they", "we"],
        "i want": ["to", "a", "the", "you"],
        "i need": ["to", "a", "the", "help"],
        "do you": ["want", "have", "know", "think", "like"],
        "can you": ["help", "send", "make", "do", "show"],
        "thank you": ["so", "for", "very"]
    })

    readonly property var baseRuWords: [
        "и", "в", "не", "на", "я", "что", "тот", "быть", "с", "он",
        "а", "весь", "это", "как", "она", "по", "но", "они", "к", "у",
        "ты", "из", "мы", "за", "вы", "так", "же", "от", "сказать", "этот",
        "который", "мочь", "человек", "о", "один", "еще", "бы", "такой", "только", "себя",
        "свое", "какой", "когда", "уже", "для", "вот", "кто", "да", "говорить", "год",
        "знать", "мой", "до", "или", "если", "время", "рука", "нет", "самый", "ни",
        "стать", "большой", "даже", "другой", "наш", "свой", "ну", "под", "где", "дело",
        "привет", "пока", "спасибо", "пожалуйста", "хорошо", "ладно", "давай", "сейчас",
        "сегодня", "завтра", "вчера", "почему", "потому", "просто", "вообще", "кстати",
        "наверное", "точно", "конечно", "очень", "супер", "класс", "круто", "норм"
    ]

    readonly property var baseRuBigrams: ({
        "привет": ["как", "что", "ты"],
        "как": ["дела", "ты", "это", "же"],
        "что": ["ты", "это", "делаешь", "за"],
        "я": ["не", "тоже", "уже", "сейчас", "хочу", "буду"],
        "не": ["знаю", "могу", "хочу", "буду", "надо"],
        "спасибо": ["большое", "за", "тебе"]
    })

    readonly property var baseRuTrigrams: ({
        "привет как": ["дела", "ты"],
        "как у": ["тебя", "вас"],
        "что ты": ["делаешь", "хочешь", "думаешь"],
        "я не": ["знаю", "могу", "хочу", "буду"]
    })

    FileView {
        id: dictFile
        path: engine.dictPath
        blockLoading: false
        onLoaded: {
            try {
                const parsed = JSON.parse(dictFile.text());
                if (parsed && typeof parsed === "object") {
                    if (parsed.unigrams) engine.userUnigrams = parsed.unigrams;
                    if (parsed.bigrams) engine.userBigrams = parsed.bigrams;
                    if (parsed.trigrams) engine.userTrigrams = parsed.trigrams;
                    if (parsed.context) engine.userContext = parsed.context;
                }
            } catch (e) {
            }
            engine.updateSuggestions();
        }
    }

    Timer {
        id: saveTimer
        interval: 1500
        repeat: false
        onTriggered: {
            if (!engine._dirty) return;
            engine._dirty = false;
            const payload = JSON.stringify({
                unigrams: engine.userUnigrams,
                bigrams: engine.userBigrams,
                trigrams: engine.userTrigrams,
                context: engine.userContext
            });
            Quickshell.execDetached([
                "sh", "-c",
                "printf '%s\\n' \"$1\" > \"$2\"",
                "sh", payload, engine.dictPath
            ]);
        }
    }

    // Debounced suggestions update - runs at most once per frame (16ms)
    Timer {
        id: suggestionsDebounceTimer
        interval: 16
        repeat: false
        onTriggered: {
            engine._suggestionsDirty = false;
            engine.updateSuggestionsSync();
        }
    }

    function scheduleSuggestionsUpdate() {
        if (!engine._suggestionsDirty) {
            engine._suggestionsDirty = true;
            suggestionsDebounceTimer.restart();
        }
    }

    function learnFromSentence(word) {
        const w = (word || "").trim().toLowerCase();
        if (w.length < 2 || !/^[a-zа-яё'-]+$/i.test(w)) return;

        // In-place mutation instead of Object.assign cloning
        userUnigrams[w] = (userUnigrams[w] || 0) + 1;

        const n = sentenceWords.length;
        if (n >= 1) {
            const p1 = sentenceWords[n - 1];
            if (!userBigrams[p1]) userBigrams[p1] = {};
            userBigrams[p1][w] = (userBigrams[p1][w] || 0) + 1;

            if (n >= 2) {
                const p2 = sentenceWords[n - 2];
                const triKey = p2 + " " + p1;
                if (!userTrigrams[triKey]) userTrigrams[triKey] = {};
                userTrigrams[triKey][w] = (userTrigrams[triKey][w] || 0) + 1;
            }

            const startIdx = Math.max(0, n - 6);
            for (let i = startIdx; i < n; ++i) {
                const topicWord = sentenceWords[i];
                if (topicWord !== w && topicWord.length >= 3) {
                    if (!userContext[topicWord]) userContext[topicWord] = {};
                    userContext[topicWord][w] = (userContext[topicWord][w] || 0) + 1;
                }
            }
        }

        _dirty = true;
        saveTimer.restart();
    }

    function contextBoostFor(candidate) {
        let boost = 0;
        const n = sentenceWords.length;
        if (n === 0) return 0;

        const baseBi = langCode === "ru" ? baseRuBigrams : baseEnBigrams;
        const baseTri = langCode === "ru" ? baseRuTrigrams : baseEnTrigrams;

        const p1 = sentenceWords[n - 1];
        const uBiRow = userBigrams[p1];
        if (uBiRow && uBiRow[candidate]) {
            boost += 25 + uBiRow[candidate] * 8;
        }
        const bBiRow = baseBi[p1];
        if (bBiRow && bBiRow.indexOf(candidate) !== -1) {
            boost += 18;
        }

        if (n >= 2) {
            const triKey = sentenceWords[n - 2] + " " + p1;
            const uTriRow = userTrigrams[triKey];
            if (uTriRow && uTriRow[candidate]) {
                boost += 45 + uTriRow[candidate] * 12;
            }
            const bTriRow = baseTri[triKey];
            if (bTriRow && bTriRow.indexOf(candidate) !== -1) {
                boost += 30;
            }
        }

        // Cached context boost - only iterate recent words (last 6)
        const startIdx = Math.max(0, n - 6);
        for (let i = startIdx; i < n; ++i) {
            const topic = sentenceWords[i];
            const ctxRow = userContext[topic];
            if (ctxRow && ctxRow[candidate]) {
                boost += Math.min(25, ctxRow[candidate] * 5);
            }
        }

        return boost;
    }

    function isOneEditAway(a, b) {
        if (!a || !b) return false;
        const lenDiff = a.length - b.length;
        if (lenDiff > 1 || lenDiff < -1) return false;
        if (a === b) return false;

        if (a.length === b.length) {
            let diffCount = 0;
            let diffPos = -1;
            for (let i = 0; i < a.length; ++i) {
                if (a[i] !== b[i]) {
                    if (diffCount === 1 && i !== diffPos + 1) return false;
                    if (diffCount === 2) return false;
                    diffCount++;
                    diffPos = i;
                }
            }
            if (diffCount === 1) return true;
            if (diffCount === 2 && a[diffPos] === b[diffPos + 1] && a[diffPos + 1] === b[diffPos]) {
                return true;
            }
            return false;
        }

        const shorter = a.length < b.length ? a : b;
        const longer = a.length < b.length ? b : a;
        let i = 0, j = 0, edits = 0;
        while (i < shorter.length && j < longer.length) {
            if (shorter[i] !== longer[j]) {
                edits++;
                if (edits > 1) return false;
                j++;
            } else {
                i++;
                j++;
            }
        }
        return true;
    }

    function applyCasing(template, candidate) {
        if (!template || template.length === 0) return candidate;
        if (template.length > 1 && template === template.toUpperCase()) {
            return candidate.toUpperCase();
        }
        if (template[0] === template[0].toUpperCase() && template[0] !== template[0].toLowerCase()) {
            return candidate.charAt(0).toUpperCase() + candidate.slice(1);
        }
        return candidate;
    }

    // Synchronous updateSuggestions - called by debounce timer
    function updateSuggestionsSync() {
        const raw = currentWord;
        const lower = raw.toLowerCase();
        const baseList = langCode === "ru" ? baseRuWords : baseEnWords;
        const baseBi = langCode === "ru" ? baseRuBigrams : baseEnBigrams;
        const baseTri = langCode === "ru" ? baseRuTrigrams : baseEnTrigrams;
        autoCorrectCandidate = "";

        // Case 1: Between words (after Spacebar)
        if (lower.length === 0) {
            const n = sentenceWords.length;
            if (n === 0) {
                suggestions = [];
                return;
            }
            const scores = {};
            const p1 = sentenceWords[n - 1];

            if (n >= 2) {
                const triKey = sentenceWords[n - 2] + " " + p1;
                const uTriRow = userTrigrams[triKey];
                if (uTriRow) {
                    const tKeys = Object.keys(uTriRow);
                    for (let i = 0; i < tKeys.length; ++i) {
                        const k = tKeys[i];
                        scores[k] = (scores[k] || 0) + 90 + uTriRow[k] * 15;
                    }
                }
                const bTriRow = baseTri[triKey];
                if (bTriRow) {
                    for (let i = 0; i < bTriRow.length; ++i) {
                        const k = bTriRow[i];
                        scores[k] = (scores[k] || 0) + 65 - i * 3;
                    }
                }
            }

            const uBiRow = userBigrams[p1];
            if (uBiRow) {
                const uKeys = Object.keys(uBiRow);
                for (let i = 0; i < uKeys.length; ++i) {
                    const k = uKeys[i];
                    scores[k] = (scores[k] || 0) + 50 + uBiRow[k] * 10;
                }
            }
            const bBiRow = baseBi[p1];
            if (bBiRow) {
                for (let i = 0; i < bBiRow.length; ++i) {
                    const k = bBiRow[i];
                    scores[k] = (scores[k] || 0) + 30 - i * 2;
                }
            }

            const candidateKeys = Object.keys(scores);
            const startIdx = Math.max(0, n - 6);
            for (let c = 0; c < candidateKeys.length; ++c) {
                const cand = candidateKeys[c];
                for (let s = startIdx; s < n; ++s) {
                    const topic = sentenceWords[s];
                    const ctxRow = userContext[topic];
                    if (ctxRow && ctxRow[cand]) {
                        scores[cand] += Math.min(20, ctxRow[cand] * 4);
                    }
                }
            }

            const ranked = candidateKeys
                .map(w => ({ word: w, score: scores[w] }))
                .sort((a, b) => b.score - a.score);
            const out = ranked.slice(0, 3).map(x => x.word);

            if (out.length < 3) {
                const uKeys = Object.keys(userUnigrams);
                uKeys.sort((a, b) => userUnigrams[b] - userUnigrams[a]);
                for (let i = 0; i < uKeys.length && out.length < 3; ++i) {
                    if (uKeys[i] !== p1 && out.indexOf(uKeys[i]) === -1) {
                        out.push(uKeys[i]);
                    }
                }
            }
            if (out.length < 3) {
                const fallbacks = langCode === "ru"
                    ? ["и", "в", "я", "не", "что"]
                    : ["the", "to", "and", "i", "is"];
                for (let i = 0; i < fallbacks.length && out.length < 3; ++i) {
                    if (fallbacks[i] !== p1 && out.indexOf(fallbacks[i]) === -1) {
                        out.push(fallbacks[i]);
                    }
                }
            }
            suggestions = out;
            return;
        }

        // Case 2: Mid-word
        const candidates = {};
        let exactExists = false;
        const uKeys = Object.keys(userUnigrams);
        for (let i = 0; i < uKeys.length; ++i) {
            const w = uKeys[i];
            const freq = userUnigrams[w];
            if (w === lower) {
                exactExists = true;
                candidates[w] = Math.max(candidates[w] || 0, 100 + freq * 8 + contextBoostFor(w));
            } else if (w.indexOf(lower) === 0) {
                candidates[w] = Math.max(candidates[w] || 0, 75 + freq * 6 - (w.length - lower.length) + contextBoostFor(w));
            } else if (lower.length >= 2 && isOneEditAway(lower, w)) {
                candidates[w] = Math.max(candidates[w] || 0, 60 + freq * 5 + contextBoostFor(w));
            }
        }
        for (let i = 0; i < baseList.length; ++i) {
            const w = baseList[i];
            const rankBonus = Math.max(1, 40 - Math.floor(i / 3));
            if (w === lower) {
                exactExists = true;
                candidates[w] = Math.max(candidates[w] || 0, 95 + rankBonus + contextBoostFor(w));
            } else if (w.indexOf(lower) === 0) {
                candidates[w] = Math.max(candidates[w] || 0, 65 + rankBonus - (w.length - lower.length) + contextBoostFor(w));
            } else if (lower.length >= 2 && isOneEditAway(lower, w)) {
                candidates[w] = Math.max(candidates[w] || 0, 55 + rankBonus + contextBoostFor(w));
            }
        }
        const sorted = Object.keys(candidates)
            .map(w => ({ word: w, score: candidates[w] }))
            .sort((a, b) => b.score - a.score);
        if (!exactExists && lower.length >= 2 && sorted.length > 0 && isOneEditAway(lower, sorted[0].word)) {
            autoCorrectCandidate = applyCasing(raw, sorted[0].word);
        }
        const out = [raw];
        for (let i = 0; i < sorted.length && out.length < 3; ++i) {
            const formatted = applyCasing(raw, sorted[i].word);
            if (out.indexOf(formatted) === -1) {
                out.push(formatted);
            }
        }
        suggestions = out;
    }

    // Legacy updateSuggestions - now just schedules the debounced update
    function updateSuggestions() {
        scheduleSuggestionsUpdate();
    }

    function commitWordToSentence(word, isSentenceEnd) {
        const w = (word || "").trim().toLowerCase();
        if (w.length > 0) {
            learnFromSentence(w);
            const nextList = sentenceWords.slice();
            nextList.push(w);
            sentenceWords = nextList;
        }
        if (isSentenceEnd) {
            sentenceWords = [];
        }
    }

    function onCharTyped(ch) {
        if (/^[a-zа-яё'-]$/i.test(ch)) {
            currentWord += ch;
            scheduleSuggestionsUpdate();
        } else {
            const endsSentence = /^[.!?…\n]$/.test(ch);
            if (currentWord.length > 0) {
                commitWordToSentence(currentWord, endsSentence);
                currentWord = "";
            } else if (endsSentence) {
                sentenceWords = [];
            }
            scheduleSuggestionsUpdate();
        }
    }

    function onBackspace() {
        if (currentWord.length > 0) {
            currentWord = currentWord.slice(0, -1);
        } else if (sentenceWords.length > 0) {
            const nextList = sentenceWords.slice();
            currentWord = nextList.pop();
            sentenceWords = nextList;
        }
        scheduleSuggestionsUpdate();
    }

    function onSpaceOrCommit(isEnter) {
        let replacement = "";
        if (autoCorrectCandidate.length > 0 && autoCorrectCandidate !== currentWord) {
            replacement = autoCorrectCandidate;
            commitWordToSentence(replacement, !!isEnter);
        } else if (currentWord.length > 0) {
            commitWordToSentence(currentWord, !!isEnter);
        } else if (isEnter) {
            sentenceWords = [];
        }
        currentWord = "";
        autoCorrectCandidate = "";
        scheduleSuggestionsUpdate();
        return replacement;
    }

    function onSuggestionAccepted(chosen) {
        commitWordToSentence(chosen, false);
        currentWord = "";
        autoCorrectCandidate = "";
        scheduleSuggestionsUpdate();
    }

    onLangCodeChanged: {
        currentWord = "";
        sentenceWords = [];
        scheduleSuggestionsUpdate();
    }
    Component.onCompleted: scheduleSuggestionsUpdate()
}