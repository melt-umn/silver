package common;

import java.util.List;
import java.util.LinkedList;

import common.exceptions.*;

/**
 * Special Java translation for Silver lists.  The main purpose is to reduce memory consumption
 * for this exceptionally common and prolific data structure.
 * 
 * <p>Similarly to StringCatter, we do special optimizations for appending lists.
 * 
 * @author tedinski
 * @see AppendCell
 */
public class ConsCell implements Typed {
	/**
	 * A shared, singleton nil object.
	 */
	public static final ConsCell nil = new NilConsCell();
	
	/**
	 * Though named head and tail, should probably be considered fst and snd. Or car and cdr.
	 */
	protected Object head, tail;
	
	/**
	 * Creates a cons cell
	 * 
	 * @param h The head element, or a thunk that evaluates to the head element.
	 * @param t The tail element, or a thunk that evaluates to the tail element.
	 */
	public ConsCell(final Object h, final Object t) {
		head = h; tail = t;
	}

	/**
	 * Creates a cons list from a Java List.
	 *
	 * @param l The list.
	 * @return An equivalent cons list.
	 */
	public static <T> ConsCell fromList(List<T> l) {
		ConsCell cons = nil;
		while(l.size() > 0) {
			T val = l.remove(l.size() - 1);
			cons = new ConsCell(val, cons);
		}
		return cons;
	}

	/**
	 * Creates a Java List from a cons list.
	 *
	 * @param l The cons list.
	 * @return An equivalent Java List.
	 */
	public static <T> List<T> toList(ConsCell cons) {
        List<T> lst = new LinkedList<T>();
		while(! cons.nil()) {
            @SuppressWarnings("unchecked")
			T val = (T) cons.head();

            cons = cons.tail();
            lst.add(val);
		}
		return lst;
	}
	
	/**
	 * Obtain the head of the cons cell, possibly evaluating that thunk to get it.
	 * 
	 * <p> NOTE: This isn't as lazy as it could be, but we prefer the invariant that we never
	 * get thunks out as a result to make things simple to reason about.
	 * 
	 * @return The head element.
	 */
	public Object head() {
		if(head instanceof Thunk) {
			head = ((Thunk<?>)head).eval();
		}
		return head;
	}
	/**
	 * Obtain the tail of the cons cell, possibly evaluating that thunk to get it.
	 * 
	 * @return The tail element.
	 */
	public ConsCell tail() {
		if(tail instanceof Thunk) {
			tail = ((Thunk<?>)tail).eval();
		}
		return (ConsCell)tail;
	}
	/**
	 * Obtain the head of the cons cell without evaluating it, to pass it on lazily.
	 *
	 * @return The head element, or a thunk that evaluates to the head element.
	 */
	protected Object lazyHead() {
		return head;
	}
	/**
	 * Determines if the list is empty.
	 * 
	 * <p>May involve evaluation of thunks for append cells.
	 * 
	 * @return Whether the list is nil.
	 * @see AppendCell#nil()
	 */
	public boolean nil() {
		return false;
	}
	/**
	 * Determine the length of the list.  Will involve evaluating the spine of the entire list.
	 * 
	 * @return The length of the list.
	 */
	public int length() {
		// return 1 + tail().length(); // Blows up the stack on big lists

		ConsCell x = this;
		int count = 0;

		while (!(x instanceof NilConsCell)) {
			x = x.tail();
			count++;
		}

		return count;
	}

	// The methods from here to getType are the Java translations of functions in
	// silver:core's List.sv that loop over a list.  A Silver function calling itself is a Java
	// method calling itself, so as Silver functions they blow up the stack on big lists.
	//
	// A parameter marked (lazy) is a value or a thunk, and is demanded where the Silver
	// function demands it.  Elements are passed on and returned without being demanded,
	// except by last, whose result is its element.  Going to the tail of an append cell
	// that has not been evaluated demands its element, here as in the Silver functions.

	// How the message of the TraceException thrown by a generated invoke starts.
	private static final String TRACE = "Error while evaluating function ";

	/**
	 * The rest of a list result, as a thunk.  The first cell of a result is computed inside the
	 * generated invoke of the Silver function, which adds the function to the Silver stack trace
	 * of an error; this does the same for the cells computed later.
	 *
	 * @param message TRACE and the full name of the Silver function, as one constant.  The
	 *   handler can run on a full stack, where linking a string concatenation overflows it
	 *   again and loses the error that was caught.
	 * @param rest Computes the rest of the result.
	 * @return A thunk for the rest of the result.
	 */
	private static Thunk<ConsCell> rest(final String message, final Thunk.Evaluable<ConsCell> rest) {
		return new Thunk<ConsCell>(() -> {
			try {
				return rest.eval();
			} catch(Throwable t) {
				throw new TraceException(message, t);
			}
		});
	}

	/**
	 * silver:core:foldlStrict
	 *
	 * <p>Each application of the operator is evaluated before the next element is looked at.
	 * (Suspending them all, as silver:core:foldl does, needs stack for each of them once
	 * the result is demanded.)  Nothing else is evaluated: the operator gets the value to
	 * start with and the elements as they are, and what it leaves unevaluated inside its
	 * result stays so.
	 *
	 * @param originCtx The origin context to call the operator with.
	 * @param f (lazy) The operator to apply.  Demanded unless the list is empty.
	 * @param i (lazy) The value to start with.  Demanded here only if the list is empty.
	 * @return The result of the operator applied left-associatively to the list.
	 */
	public Object foldlStrict(final OriginContext originCtx, final Object f, final Object i) {
		Object result = i;
		for(ConsCell l = this; !l.nil(); l = l.tail()) {
			result = Util.<NodeFactory<?>>demand(f).invoke(originCtx, new Object[]{result, l.lazyHead()}, null);
		}
		return Util.demand(result);
	}

	/**
	 * silver:core:filter
	 *
	 * <p>Evaluates the list up to the first element that is kept. The rest of the result is a thunk.
	 *
	 * @param originCtx The origin context to call the filter function with.
	 * @param f (lazy) The filter function.
	 * @return The elements that f returns true for.
	 */
	public ConsCell filter(final OriginContext originCtx, final Object f) {
		for(ConsCell l = this; !l.nil(); l = l.tail()) {
			final Object h = l.lazyHead();
			if(Util.<NodeFactory<Boolean>>demand(f).invoke(originCtx, new Object[]{h}, null)) {
				final ConsCell kept = l;
				return new ConsCell(h, rest(TRACE + "silver:core:filter", () -> kept.tail().filter(originCtx, f)));
			}
		}
		return nil;
	}

	/**
	 * silver:core:containsBy
	 *
	 * @param originCtx The origin context to call the equality function with.
	 * @param eq (lazy) The equality function.
	 * @param elem (lazy) The element to search for.
	 * @return Whether eq returns true for elem and some element of the list.
	 */
	public boolean containsBy(final OriginContext originCtx, final Object eq, final Object elem) {
		for(ConsCell l = this; !l.nil(); l = l.tail()) {
			if(Util.<NodeFactory<Boolean>>demand(eq).invoke(originCtx, new Object[]{elem, l.lazyHead()}, null)) {
				return true;
			}
		}
		return false;
	}

	/**
	 * silver:core:nubBy
	 *
	 * <p>Evaluates the list up to the next element that is kept. The rest of the result is a thunk.
	 *
	 * @param originCtx The origin context to call the equality function with.
	 * @param eq (lazy) The equality function.
	 * @return The elements that eq returns false for with every element kept before them.
	 */
	public ConsCell nubBy(final OriginContext originCtx, final Object eq) {
		if(nil()) {
			return nil;
		}
		final ConsCell first = new ConsCell(lazyHead(), null);
		first.tail = rest(TRACE + "silver:core:nubBy", () -> tail().nubByRest(originCtx, eq, first, first));
		return first;
	}

	/**
	 * The result of nubBy from this list on.
	 *
	 * @param first The first cell of the result.
	 * @param last The last cell of the result so far, the one whose tail this computes.
	 *   The cells from first to last hold the elements kept so far.
	 */
	private ConsCell nubByRest(final OriginContext originCtx, final Object eq, final ConsCell first, final ConsCell last) {
		for(ConsCell l = this; !l.nil(); l = l.tail()) {
			final Object h = l.lazyHead();
			boolean duplicate = false;
			for(ConsCell k = first; ; k = k.tail()) {
				if(Util.<NodeFactory<Boolean>>demand(eq).invoke(originCtx, new Object[]{k.lazyHead(), h}, null)) {
					duplicate = true;
					break;
				}
				if(k == last) {
					break;
				}
			}
			if(!duplicate) {
				final ConsCell kept = l;
				final ConsCell next = new ConsCell(h, null);
				next.tail = rest(TRACE + "silver:core:nubBy", () -> kept.tail().nubByRest(originCtx, eq, first, next));
				return next;
			}
		}
		return nil;
	}

	/**
	 * silver:core:uniqBy
	 *
	 * <p>Evaluates the list up to the cell that follows its first run of equal elements. The rest of the result is a thunk.
	 *
	 * @param originCtx The origin context to call the equality function with.
	 * @param eq (lazy) The equality function.
	 * @return The last element of each run of consecutive elements that eq returns true for.
	 */
	public ConsCell uniqBy(final OriginContext originCtx, final Object eq) {
		ConsCell l = this;
		if(l.nil()) {
			return l;
		}
		for(ConsCell t = l.tail(); !t.nil(); l = t, t = t.tail()) {
			final Object h = l.lazyHead();
			if(!Util.<NodeFactory<Boolean>>demand(eq).invoke(originCtx, new Object[]{h, t.lazyHead()}, null)) {
				final ConsCell next = t;
				return new ConsCell(h, rest(TRACE + "silver:core:uniqBy", () -> next.uniqBy(originCtx, eq)));
			}
		}
		return l;
	}

	/**
	 * silver:core:removeBy
	 *
	 * <p>Evaluates the list up to the first element that is kept. The rest of the result is a thunk.
	 *
	 * @param originCtx The origin context to call the equality function with.
	 * @param eq (lazy) The equality function.
	 * @param x (lazy) The element to remove.
	 * @return The elements that eq returns false for with x.
	 */
	public ConsCell removeBy(final OriginContext originCtx, final Object eq, final Object x) {
		for(ConsCell l = this; !l.nil(); l = l.tail()) {
			final Object h = l.lazyHead();
			if(!Util.<NodeFactory<Boolean>>demand(eq).invoke(originCtx, new Object[]{x, h}, null)) {
				final ConsCell kept = l;
				return new ConsCell(h, rest(TRACE + "silver:core:removeBy", () -> kept.tail().removeBy(originCtx, eq, x)));
			}
		}
		return nil;
	}

	/**
	 * silver:core:removeAllBy, where this list holds the elements to remove.
	 *
	 * <p>Evaluates xs up to the first element that is kept. The rest of the result is a thunk.
	 *
	 * @param originCtx The origin context to call the equality function with.
	 * @param eq (lazy) The equality function.
	 * @param xs (lazy) The list to remove elements from.
	 * @return The elements of xs that eq returns false for with every element of this list.
	 */
	public ConsCell removeAllFrom(final OriginContext originCtx, final Object eq, final Object xs) {
		// The Silver function goes through all of this list before it demands xs.
		for(ConsCell l = this; !l.nil(); l = l.tail()) {}
		final ConsCell from = Util.demand(xs);
		return nil() ? from : from.removeAllOf(originCtx, eq, this);
	}

	/**
	 * The elements of this list that eq returns false for with every element of ys.
	 */
	private ConsCell removeAllOf(final OriginContext originCtx, final Object eq, final ConsCell ys) {
		for(ConsCell l = this; !l.nil(); l = l.tail()) {
			final Object h = l.lazyHead();
			boolean remove = false;
			for(ConsCell y = ys; !remove && !y.nil(); y = y.tail()) {
				remove = Util.<NodeFactory<Boolean>>demand(eq).invoke(originCtx, new Object[]{y.lazyHead(), h}, null);
			}
			if(!remove) {
				final ConsCell kept = l;
				return new ConsCell(h, rest(TRACE + "silver:core:removeAllBy", () -> kept.tail().removeAllOf(originCtx, eq, ys)));
			}
		}
		return nil;
	}

	/**
	 * silver:core:last
	 *
	 * @return The last element of the list.
	 */
	public Object last() {
		ConsCell l = this;
		for(ConsCell t = l.tail(); !t.nil(); t = t.tail()) {
			l = t;
		}
		return l.head();
	}

	/**
	 * silver:core:drop
	 *
	 * @param number (lazy) The number of elements to drop.
	 * @return The list without its first number elements.
	 */
	public ConsCell drop(final Object number) {
		ConsCell l = this;
		if(!l.nil()) {
			for(int n = Util.<Integer>demand(number); n > 0 && !l.nil(); n--) {
				l = l.tail();
			}
		}
		return l;
	}

	/**
	 * silver:core:dropWhile
	 *
	 * @param originCtx The origin context to call the function with.
	 * @param f (lazy) The function that says whether to drop an element.
	 * @return The list from the first element that f returns false for.
	 */
	public ConsCell dropWhile(final OriginContext originCtx, final Object f) {
		ConsCell l = this;
		while(!l.nil() && Util.<NodeFactory<Boolean>>demand(f).invoke(originCtx, new Object[]{l.lazyHead()}, null)) {
			l = l.tail();
		}
		return l;
	}

	/**
	 * silver:core:positionOfHelper
	 *
	 * @param originCtx The origin context to call the equality function with.
	 * @param eq (lazy) The equality function.
	 * @param x (lazy) The element to search for.
	 * @param currentPos (lazy) The position of the first element of this list.
	 * @return The position of the first element that eq returns true for with x, or -1.
	 */
	public int positionOf(final OriginContext originCtx, final Object eq, final Object x, final Object currentPos) {
		int offset = 0;
		for(ConsCell l = this; !l.nil(); l = l.tail()) {
			if(Util.<NodeFactory<Boolean>>demand(eq).invoke(originCtx, new Object[]{x, l.lazyHead()}, null)) {
				return Util.<Integer>demand(currentPos) + offset;
			}
			offset++;
		}
		return -1;
	}

	/**
	 * silver:core:reverseHelp
	 *
	 * @param sofar (lazy) The list to put the reversed elements in front of.
	 * @return The elements of the list in reverse order, followed by sofar.
	 */
	public ConsCell reverseOnto(final Object sofar) {
		Object result = sofar;
		for(ConsCell l = this; !l.nil(); l = l.tail()) {
			result = new ConsCell(l.lazyHead(), result);
		}
		return Util.demand(result);
	}
	
	@Override
	public AppTypeRep getType() {
		try {
			// The type of a list is the type of its tail, but the type of its tail may be [a].
			// Unify the parameter with the type of the head to constrain this type variable.

			// AppTypeRep tailType = tail().getType(); // Blows up the stack on big lists
			// if (!TypeRep.unify(tailType.arg, Reflection.getType(head()))) {
			// 	throw new SilverInternalError("Unification failed.");
			// } else {
			// 	return tailType;
			// }

			TypeRep tvar = new VarTypeRep();
			ConsCell x = this;

			while (!(x instanceof NilConsCell)) {
				if (!TypeRep.unify(tvar, Reflection.getType(x.head()))) {
					throw new SilverInternalError("Failed to construct list type - got a non-homogenous list!");
				}
				x = x.tail();
			}

			return new AppTypeRep(new BaseTypeRep("[]"), tvar);

		} catch (SilverException e) {
			throw new TraceException("While constructing type of list", e);
		}
	}
	
	protected static class NilConsCell extends ConsCell {
		public NilConsCell() {
			super(null,null);
		}

		@Override
		public Object head() {
			throw new SilverError("Requested head of nil.");
		}
		@Override
		protected Object lazyHead() {
			throw new SilverError("Requested head of nil.");
		}
		@Override
		public boolean nil() {
			return true;
		}
		@Override
		public ConsCell tail() {
			throw new SilverError("Requested tail of nil.");
		}
		@Override
		public int length() {
			return 0;
		}

		@Override
		public AppTypeRep getType() {
			return new AppTypeRep(new BaseTypeRep("[]"), new VarTypeRep());
		}
	}
	
}
