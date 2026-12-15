using System;
using System.Collections.Generic;

namespace TheRituals
{
    public enum RitualPhase
    {
        Preparation,
        Invocation,
        Alignment,
        Completion,
        Failed
    }

    public class GameManager
    {
        public static GameManager Instance { get; private set; }

        public RitualPhase CurrentPhase { get; private set; }
        public int ActiveCycle { get; private set; }
        public int RequiredOfferings { get; private set; }
        public float SanityLevel { get; private set; }

        private readonly Dictionary<string, int> _offerings = new Dictionary<string, int>();
        public event Action<RitualPhase> OnPhaseChanged;

        public GameManager(int requiredOfferings = 5)
        {
            Instance = this;
            RequiredOfferings = Math.Max(1, requiredOfferings);
            ResetSession();
        }

        public void ResetSession()
        {
            _offerings.Clear();
            ActiveCycle = 1;
            SanityLevel = 100f;
            SetPhase(RitualPhase.Preparation);
        }
.IsNullOrWhiteSpace(itemId) >> CurrentPhase == RitualPhase.Failed)
            {
                return 
        public bool Regifalse;
            }

            if (_offering_) id = managert
#again its more boring to write code by usinq imagination like i don't likr 