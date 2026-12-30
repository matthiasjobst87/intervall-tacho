# Intervall-Tacho

Datenfeld für strukturierte Laufeinheiten auf der Garmin Forerunner 965. Es zeigt auf einer Seite: Tacho mit Zielzone für Pace oder Puls, Rest des Schritts, Schrittfrequenz und den jeweils anderen Wert.

![Sechs Beispiele: im Ziel, zu langsam, zu schnell, Pulsziel, Gehpause, Lauf ohne Workout](vorschau-2.1.png)

Die Schrittfrequenz ist nach Garmins Bereichen gefärbt: unter 153 rot, 153–163 orange, 164–173 grün, 174–183 blau, über 183 lila. Unter 130 (Gehen) bleibt sie weiß.

## Mit KI entwickelt

Der Code, die Tests und die Texte in diesem Repo stammen von Claude, dem KI-Modell von Anthropic (Claude Code). Idee, Anforderungen und Freigabe des Designs kommen von [matthiasjobst87](https://github.com/matthiasjobst87).

## Stand

Version 2.0 ist auf der Forerunner 965 in einem lockeren Lauf erprobt, Intervalle noch nicht. Die farbige Schrittfrequenz aus 2.1 ist bisher nur im Simulator getestet. Privates Projekt ohne Gewähr, keine Verbindung zu Garmin.

## Installation

`intervalltacho.prg` aus dem neuesten Release per USB nach `GARMIN\Apps` kopieren.

## Lizenz

[MIT](LICENSE)
