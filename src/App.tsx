import { useEffect, useMemo, useRef, useState } from "react";

type IconName =
  | "back"
  | "forward"
  | "heart"
  | "list"
  | "pause"
  | "play"
  | "repeat"
  | "search"
  | "shuffle"
  | "skipBack"
  | "skipForward"
  | "volume";

type Track = {
  title: string;
  artist: string;
  duration: number;
  accent: string;
};

const tracks: Track[] = [
  { title: "Slow Motion", artist: "Crescent Avenue", duration: 278, accent: "#78c9ff" },
  { title: "Pacific Coast", artist: "Mila Hart", duration: 222, accent: "#8a8cff" },
  { title: "Afterimage", artist: "Saturn Return", duration: 253, accent: "#dd8cff" },
  { title: "Blue Hours", artist: "León Vale", duration: 244, accent: "#64ead9" },
];

const formatTime = (seconds: number) => {
  const value = Math.max(0, Math.floor(seconds));
  return `${Math.floor(value / 60)}:${String(value % 60).padStart(2, "0")}`;
};

function Icon({ name, size = 20 }: { name: IconName; size?: number }) {
  const paths: Record<IconName, React.ReactNode> = {
    back: (
      <>
        <path d="m15 18-6-6 6-6" />
      </>
    ),
    forward: (
      <>
        <path d="m9 18 6-6-6-6" />
      </>
    ),
    heart: (
      <>
        <path d="M20.8 4.6a5.5 5.5 0 0 0-7.8 0L12 5.7l-1.1-1.1a5.5 5.5 0 0 0-7.8 7.8l1.1 1.1L12 21l7.8-7.5 1.1-1.1a5.5 5.5 0 0 0-.1-7.8Z" />
      </>
    ),
    list: (
      <>
        <path d="M8 6h13M8 12h13M8 18h13" />
        <path d="M3 6h.01M3 12h.01M3 18h.01" />
      </>
    ),
    pause: (
      <>
        <path d="M9 5v14M15 5v14" />
      </>
    ),
    play: (
      <>
        <path d="m8 5 11 7-11 7V5Z" />
      </>
    ),
    repeat: (
      <>
        <path d="m17 2 4 4-4 4" />
        <path d="M3 11V9a3 3 0 0 1 3-3h15M7 22l-4-4 4-4" />
        <path d="M21 13v2a3 3 0 0 1-3 3H3" />
      </>
    ),
    search: (
      <>
        <circle cx="11" cy="11" r="7" />
        <path d="m20 20-4-4" />
      </>
    ),
    shuffle: (
      <>
        <path d="M16 3h5v5M4 20 21 3M21 16v5h-5M15 15l6 6M4 4l5 5" />
      </>
    ),
    skipBack: (
      <>
        <path d="M19 20 9 12l10-8v16ZM5 19V5" />
      </>
    ),
    skipForward: (
      <>
        <path d="m5 4 10 8-10 8V4ZM19 5v14" />
      </>
    ),
    volume: (
      <>
        <path d="M11 5 6 9H2v6h4l5 4V5Z" />
        <path d="M15.5 8.5a5 5 0 0 1 0 7M18 6a8.5 8.5 0 0 1 0 12" />
      </>
    ),
  };

  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill={name === "play" ? "currentColor" : "none"}
      stroke="currentColor"
      strokeWidth="1.7"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      {paths[name]}
    </svg>
  );
}

function CoverArt({ accent, small = false }: { accent: string; small?: boolean }) {
  return (
    <div
      className={small ? "cover-art cover-art--small" : "cover-art"}
      style={{ "--accent": accent } as React.CSSProperties}
    >
      <div className="cover-orbit cover-orbit--one" />
      <div className="cover-orbit cover-orbit--two" />
      <div className="cover-sphere" />
      {!small && (
        <>
          <span className="cover-label">Glasswave</span>
          <span className="cover-index">003</span>
        </>
      )}
    </div>
  );
}

function App() {
  const [currentIndex, setCurrentIndex] = useState(0);
  const [playing, setPlaying] = useState(true);
  const [elapsed, setElapsed] = useState(83);
  const [liked, setLiked] = useState(false);
  const [shuffle, setShuffle] = useState(false);
  const [repeat, setRepeat] = useState(false);
  const [queueOpen, setQueueOpen] = useState(false);
  const intervalRef = useRef<number | null>(null);
  const current = tracks[currentIndex];

  const progress = useMemo(() => (elapsed / current.duration) * 100, [elapsed, current.duration]);

  useEffect(() => {
    if (!playing) return;
    intervalRef.current = window.setInterval(() => {
      setElapsed((value) => {
        if (value < current.duration) return value + 1;
        if (repeat) return 0;
        setCurrentIndex((index) => (index + 1) % tracks.length);
        return 0;
      });
    }, 1000);
    return () => {
      if (intervalRef.current) window.clearInterval(intervalRef.current);
    };
  }, [playing, current.duration, repeat]);

  const changeTrack = (direction: number) => {
    setCurrentIndex((index) => (index + direction + tracks.length) % tracks.length);
    setElapsed(0);
    setPlaying(true);
  };

  const selectTrack = (index: number) => {
    setCurrentIndex(index);
    setElapsed(0);
    setPlaying(true);
  };

  return (
    <main className="app-shell">
      <div className="ambient ambient--one" />
      <div className="ambient ambient--two" />
      <section className="phone-shell">
        <div className="system-bar" aria-hidden="true">
          <span>9:41</span>
          <div className="system-icons">
            <i className="signal" />
            <i className="wifi" />
            <i className="battery" />
          </div>
        </div>

        <header className="app-bar">
          <button className="icon-button" aria-label="Go back">
            <Icon name="back" size={25} />
          </button>
          <div>
            <span>Now playing</span>
            <strong>Glasswave Selects</strong>
          </div>
          <button className="more-button" aria-label="More options">
            <i />
            <i />
            <i />
          </button>
        </header>

        <div className="player-content">
          <div className={playing ? "art-frame is-playing" : "art-frame"}>
            <CoverArt accent={current.accent} />
            <span className="lossless-chip">
              <span /> Lossless
            </span>
          </div>

          <div className="track-heading">
            <div>
              <h1>{current.title}</h1>
              <p className="artist">{current.artist} · Night Drive Radio</p>
            </div>
            <button
              className={liked ? "icon-button like-button active" : "icon-button like-button"}
              onClick={() => setLiked(!liked)}
              aria-label={liked ? "Remove from favorites" : "Add to favorites"}
            >
              <Icon name="heart" size={24} />
            </button>
          </div>

          <div className="timeline">
            <input
              aria-label="Track progress"
              type="range"
              min="0"
              max={current.duration}
              value={elapsed}
              onChange={(event) => setElapsed(Number(event.target.value))}
              style={{ "--range-progress": `${progress}%` } as React.CSSProperties}
            />
            <div className="time-labels">
              <span>{formatTime(elapsed)}</span>
              <span>{formatTime(current.duration)}</span>
            </div>
          </div>

          <div className="transport">
            <button
              className={shuffle ? "icon-button active" : "icon-button"}
              onClick={() => setShuffle(!shuffle)}
              aria-label="Toggle shuffle"
            >
              <Icon name="shuffle" size={21} />
            </button>
            <button
              className="icon-button skip"
              onClick={() => changeTrack(-1)}
              aria-label="Previous track"
            >
              <Icon name="skipBack" size={29} />
            </button>
            <button
              className="play-button"
              onClick={() => setPlaying(!playing)}
              aria-label={playing ? "Pause" : "Play"}
            >
              <Icon name={playing ? "pause" : "play"} size={30} />
            </button>
            <button
              className="icon-button skip"
              onClick={() => changeTrack(1)}
              aria-label="Next track"
            >
              <Icon name="skipForward" size={29} />
            </button>
            <button
              className={repeat ? "icon-button active" : "icon-button"}
              onClick={() => setRepeat(!repeat)}
              aria-label="Toggle repeat"
            >
              <Icon name="repeat" size={21} />
            </button>
          </div>

          <button
            className="queue-peek"
            onClick={() => setQueueOpen(!queueOpen)}
            aria-expanded={queueOpen}
          >
            <span className="queue-art-stack">
              <CoverArt accent={tracks[(currentIndex + 1) % tracks.length].accent} small />
              <CoverArt accent={tracks[(currentIndex + 2) % tracks.length].accent} small />
            </span>
            <span>
              <small>Up next</small>
              <strong>{tracks[(currentIndex + 1) % tracks.length].title}</strong>
            </span>
            <Icon name={queueOpen ? "back" : "forward"} size={20} />
          </button>

          <div className={queueOpen ? "queue open" : "queue"}>
            <div className="queue-header">
              <h2>Playing next</h2>
              <button onClick={() => setQueueOpen(false)}>Close</button>
            </div>
            {tracks.map((track, index) => (
              <button
                key={track.title}
                className={index === currentIndex ? "queue-track current" : "queue-track"}
                onClick={() => selectTrack(index)}
              >
                <CoverArt accent={track.accent} small />
                <span className="queue-info">
                  <strong>{track.title}</strong>
                  <span>{track.artist}</span>
                </span>
                {index === currentIndex && (
                  <span className="equalizer">
                    <i />
                    <i />
                    <i />
                  </span>
                )}
                <span className="queue-duration">{formatTime(track.duration)}</span>
              </button>
            ))}
          </div>
        </div>

        <nav className="bottom-nav" aria-label="App navigation">
          <button className="active">
            <span className="nav-wave">
              <i />
              <i />
              <i />
            </span>
            <small>Listen</small>
          </button>
          <button>
            <Icon name="search" size={22} />
            <small>Discover</small>
          </button>
          <button>
            <Icon name="list" size={22} />
            <small>Library</small>
          </button>
        </nav>
        <div className="gesture-bar" aria-hidden="true">
          <span />
        </div>
      </section>
    </main>
  );
}

export default App;
